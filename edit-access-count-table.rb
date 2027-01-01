#!/bin/env ruby

out = []

current = ARGF.read.each_line.map {|i|
  _void, month, this, prev, total, _extra = i.split("|").map(&:to_i)
  ["", month, this, prev, sprintf("%+d", (this - prev)), ""]
}

out += current.map {|i| i.join("|") }

this_total = current.map {|i| i[2] }.sum
prev_total = current.map {|i| i[3] }.sum

out.push ["", "合計", this_total, prev_total, sprintf("%+d", this_total - prev_total), ""].join("|")

this_mean = this_total / 12.0
prev_mean = prev_total / 12.0

out.push ["", "月平均", sprintf("%.1f", this_mean), sprintf("%.1f", prev_mean), sprintf("%+.1f", this_mean - prev_mean), ""].join("|")

puts out
