#!/bin/env ruby
require 'time'
require 'optparse'

LogRecord = Struct.new(
  :host,
  :identity,
  :user,
  :time,
  :method,
  :resource,
  :version,
  :status,
  :bytes,
  :referer,
  :ua
)

module Parser
  def self.parse log
    records = []
    known_record = Set.new

    log.each do |line|
      if %r#(?<host>\S+)\s+(?<identity>\S+)\s+(?<user>\S+)\s+\[(?<time>.*?)\]\s+"(?:(?<method>\S+)\s+)?(?<resource>.*?)?(?:\s+(?<version>HTTP/[\d.]+)?)?"\s+(?<status>\d+)\s+(?<bytes>\d+)\s+"(?<referer>.*?)"\s+"(?<ua>.*)"# =~ line
        ts = Time.strptime(time, '%d/%b/%Y:%H:%M:%S %z')
        rst = [ts.to_i.to_s,host,resource,ua].join(":")
        if known_record.include?(rst)
          #$stderr.puts rst
          next
        end
        known_record.add(rst)

        records.push LogRecord.new(
          host, identity, user, ts, method, resource, version, status.to_i, bytes.to_i, referer, ua
        )

        if records.length % 100000 == 0
          $stderr.puts records.length
        end
      elsif /^\s+$/ =~ line
        next
      else
        abort "Unable to parse line: #{line}"
      end
    end

    $stderr.puts "SORTING..."
    records.sort_by {|i| i.time }
  end

  def self.exclude_bots logs
    logs.reject do |i|
      /\bBot$/ =~ i.ua or
      /bot\b/i =~ i.ua or
      /bytespider/i =~ i.ua or
      ["+http://", "+https://"].any? {|ptn| i.ua.include?(ptn) }
    end
  end

  def self.exclude_bots_check logs
    logs.each do |i|
      if /\bBot$/ =~ i.ua or
      /bot\b/i =~ i.ua or
      ["+http://", "+https://"].any? {|ptn| i.ua.include?(ptn) }
        puts i.ua
      end
    end
  end

  def self.exclude_notok logs
    logs.reject do |i|
      not (200..299).include? i.status
    end
  end

  def self.exclude_notok_check logs
    logs.each do |i|
      if !i or not (200..299).include? i.status
        puts i
      end
    end
  end

  INJECTION = /\b(?:pg_)?sleep\s*\(\s*\d|\bwaitfor\s+delay\b/i

  def self.injection? i
    [i.resource, i.referer, i.ua].any? do |field|
      str = field.b.tr("+", " ").gsub(/%[0-9a-f]{2}/i) do |s|
        s[1, 2].hex.chr
      end

      INJECTION.match? str
    end
  end

  def self.exclude_injection logs
    banned = {}
    logs.reject do |i|
      result = injection? i
      if result
        banned[i.host] = i.time + 600
      else
        if banned[i.host] && banned[i.host] > i.time
          result = true
        end
      end
      result
    end
  end
end

def parse_argopts
  opts = ARGV.getopts(":m:marshal:")

  opts
end
