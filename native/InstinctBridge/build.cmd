@echo off
rem Builds InstinctBridge.dll (x64, Release). Run from "x64 Native Tools Command Prompt for VS 2022",
rem or let this script call vcvars64.bat from a default Visual Studio 2022 Build Tools install.
setlocal
cd /d "%~dp0"
where cl >nul 2>nul || call "%ProgramFiles(x86)%\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
cl.exe /nologo /O2 /MD /EHsc /std:c++20 /LD InstinctBridge.cpp /link /OUT:InstinctBridge.dll
if errorlevel 1 exit /b 1
echo Built %cd%\InstinctBridge.dll
