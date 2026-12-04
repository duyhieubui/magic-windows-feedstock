#include <stdio.h>
#include <stdlib.h>
#include <tcl.h>

static int MagicAppInit(Tcl_Interp *interp)
{
    if (Tcl_Init(interp) == TCL_OK && Tcl_Eval(interp,
        "if {![info exists env(CAD_ROOT)] || $env(CAD_ROOT) eq {}} {"
        "  set env(CAD_ROOT) [file normalize [file join"
        "      [file dirname [info nameofexecutable]] .. lib]]"
        "}; set CAD_ROOT $env(CAD_ROOT); set batch_mode true;"
        "source [file join $env(CAD_ROOT) magic tcl magic.tcl]") == TCL_OK)
        return TCL_OK;

    const char *trace = Tcl_GetVar(interp, "errorInfo", TCL_GLOBAL_ONLY);
    fprintf(stderr, "%s\n", trace ? trace : Tcl_GetStringResult(interp));
    Tcl_Exit(1);
    return TCL_ERROR;
}

int main(int argc, char **argv)
{
    char **args = calloc((size_t)argc + 2, sizeof(*args));
    if (args == NULL) return 1;
    args[0] = argv[0];
    /* Tcl_Main treats a first positional argument as a plain Tcl script. */
    args[1] = "-dnull";
    for (int i = 1; i < argc; ++i) args[i + 1] = argv[i];
    Tcl_Main(argc + 1, args, MagicAppInit);
    free(args);
    return 0;
}
