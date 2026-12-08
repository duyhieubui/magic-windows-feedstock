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
    if {$type == 6 && $datatype == 6 && $length == 10 &&
        [string range $gds [expr {$offset + 4}] [expr {$offset + 9}]] eq "smoke\x00"} {
        set found_name 1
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
close [open smoke.ok w]
quit -noprompt
