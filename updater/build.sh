#!/bin/bash
# builds AM Updater against the .NET 4.5 reference files only: a function Windows does not have is then a build error (1.2 was built without this and did not run on Windows)
cd "$(dirname "$0")"; A=${API:-/usr/lib/mono/4.5-api}; F="-langversion:5 -nostdlib -noconfig -lib:$A"
for x in mscorlib System System.Core System.Drawing System.Windows.Forms System.IO.Compression System.IO.Compression.FileSystem; do F="$F -r:$A/$x.dll"; done
mcs $F -target:winexe -win32icon:am.ico -out:AMUpdater.exe AMUpdater.cs && mcs $F -d:TEST -out:test.exe AMUpdater.cs && echo built
