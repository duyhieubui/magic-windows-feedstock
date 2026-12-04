#!/usr/bin/env bash
set -euxo pipefail

lib=$(cygpath -am "$LIBRARY_PREFIX")
install_root=$(cygpath -au "$LIBRARY_PREFIX")
src=$(cygpath -au "$SRC_DIR")
python=$(cygpath -am "$MAGIC_BUILD_PYTHON")
recipe=$(cygpath -u "$RECIPE_DIR")
cd "$src"
mkdir -p conda-tcl-config
cat > conda-tcl-config/tclConfig.sh <<EOF
TCL_VERSION='8.6'
TCL_EXEC_PREFIX='$lib'
TCL_LIB_SPEC='-L$lib/lib -ltcl86t'
TCL_STUB_LIB_SPEC='-L$lib/lib -ltclstub86'
TCL_INCLUDE_SPEC='-I$lib/include'
TCL_LIB_FILE='tcl86t.lib'
EOF

# Use the same MinGW ABI as the Windows dependency packages. MSYS is only
# needed for the build tools; the installed executable and Tcl DLL are native.
export CC=x86_64-w64-mingw32-gcc
export CFLAGS='-O2 -std=gnu17 -fpermissive -Wno-incompatible-pointer-types -Wno-implicit-function-declaration'
export CPPFLAGS="-I$lib/include"
export LDFLAGS="-L$lib/lib"
bash ./configure --host=x86_64-w64-mingw32 --prefix="$install_root" \
    --without-x --without-tk --without-cairo --without-opengl \
    --disable-locking --disable-threads --disable-magic-builddate \
    --with-tcl="$src/conda-tcl-config" \
    --with-tclincls="$lib/include" --with-tcllibs="$lib/lib"
grep -Eq '^ZLIB_FLAG[[:space:]]*=[[:space:]]+-lz' defs.mak

# Conda names the Windows executable python.exe; invoke the generator directly
# instead of relying on configure's python3 shebang.
"$python" scripts/makedbh database/database.h.in database/database.h
flags=(SHDLIB_EXT=.dll 'LDDL_FLAGS=-shared -Wl,--export-all-symbols'
       "MAGICSRC=$src" "BUILD_TOP=$src"
       TOP_EXTRA_LIBS=-lws2_32 "MCPP=$python \${MAGICSRC}/scripts/preproc.py -ccomm")
make -j"${CPU_COUNT:-2}" "${flags[@]}"
make "${flags[@]}" install

# The upstream HTML aliases are installed as symlinks, which Windows conda
# packages cannot reliably deploy. Preserve the same URLs as regular files.
for alias in "$lib/lib/magic/doc/html/"{calma,ext}.html; do
    if [[ -L "$alias" ]]; then
        cp -L "$alias" "$alias.copy"
        rm "$alias"
        mv "$alias.copy" "$alias"
    fi
done
rm -f "$lib/bin/"{magic,ext2spice,ext2sim} "$lib/lib/magic/tcl/"{magicexec,magicdnull}.exe
"$CC" -std=c17 -O2 -I"$lib/include" -o "$lib/bin/magic.exe" \
    "$recipe/magic_main.c" "$lib/lib/tcl86t.lib"
