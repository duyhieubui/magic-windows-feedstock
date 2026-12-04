# Exercise the Tcl launcher, cell database, and native binary GDS writer.
tech load scmos
load smoke -silent
box 0 0 10 10
paint metal1
save smoke
save smoke
gds write smoke
if {![file exists smoke.mag] || [file size smoke.mag] == 0 ||
    ![file exists smoke.gds] || [file size smoke.gds] == 0} {
    error "Magic did not write its layout files"
}
quit -noprompt
