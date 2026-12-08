# Exercise the Tcl launcher, cell database, and native binary GDS writer.
tech load scmos
load smoke -silent
box 0 0 10 10
paint metal1
save smoke
box 10 10 20 20
paint metal2
save smoke
gds write smoke
if {![file exists smoke.mag] || [file size smoke.mag] == 0 ||
    ![file exists smoke.gds] || [file size smoke.gds] == 0} {
    error "Magic did not write its layout files"
}

set f [open smoke.mag rb]
set mag [read $f]
close $f
if {[string first "\r" $mag] >= 0 || [string first {<< metal2 >>} $mag] < 0} {
    error "Magic did not preserve the second save as an LF layout file"
}

# Read GDS record headers. The five-character structure name makes the
# STRNAME record ten bytes long, so its length field includes an LF byte.
set f [open smoke.gds rb]
set gds [read $f]
close $f
set size [string length $gds]
set offset 0
set structure_start -1
set structure_end -1
set name_offset -1
set found_name 0
set found_xy 0
set found_end 0
while {$offset + 4 <= $size} {
    binary scan $gds @${offset}cu4 header
    lassign $header hi lo type datatype
    set length [expr {($hi << 8) | $lo}]
    if {$length < 4 || $length % 2 != 0 || $offset + $length > $size} {
        error "Invalid GDS record at byte $offset (length $length)"
    }
    if {$type == 5} { set structure_start $offset }
    if {$type == 7} { set structure_end [expr {$offset + $length - 1}] }
    if {$type == 6 && $datatype == 6 && $length == 10 &&
        [string range $gds [expr {$offset + 4}] [expr {$offset + 9}]] eq "smoke\x00"} {
        set found_name 1
        set name_offset [expr {$offset + 4}]
    }
    if {$type == 16 && $datatype == 3 && $length >= 20} { set found_xy 1 }
    incr offset $length
    if {$type == 4 && $length == 4} {
        set found_end 1
        break
    }
}
if {!$found_name || !$found_xy || !$found_end} {
    error "GDS output lacks the expected structure, geometry, or ENDLIB record"
}

# The first cell already exists. Skipping it must seek back to the next
# BGNSTR record and still import the second cell from this library.
set structure [string range $gds $structure_start $structure_end]
set name_pos [expr {$name_offset - $structure_start}]
set later [string replace $structure $name_pos [expr {$name_pos + 4}] later]
set f [open reread.gds wb]
puts -nonewline $f [string range $gds 0 $structure_end]$later[string range $gds [expr {$structure_end + 1}] end]
close $f
gds noduplicates true
gds read reread.gds
if {[lsearch -exact [cellname list allcells] later] < 0} {
    error "GDS import did not resume after the existing cell"
}
close [open smoke.ok w]
quit -noprompt
