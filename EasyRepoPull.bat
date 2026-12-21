@echo off
setlocal EnableExtensions EnableDelayedExpansion
title EasyRepoPull

set "TOOL_URL=https://github.com/mithraskuipers/EasyRepoPull/archive/HEAD.zip"
set "TOOL_FILES=README.md repos.example.txt .gitignore .gitattributes hooks\pre-commit hooks\commit-msg EasyRepoPull.bat"
set "LIST=%~dp0repos.txt"
set "DEST=%~dp0repos"

rem Colors
for /f %%e in ('echo prompt $E ^| cmd') do set "ESC=%%e"
set "R=!ESC![0m"
set "W=!ESC![97m"
set "D=!ESC![90m"
set "C=!ESC![96m"
set "G=!ESC![92m"
set "Y=!ESC![93m"
set "RED=!ESC![91m"

set "CURL=%SystemRoot%\System32\curl.exe"
set "TAR=%SystemRoot%\System32\tar.exe"
if not exist "%CURL%" goto toosold
if not exist "%TAR%" goto toosold

rem Enable the commit guards if this folder is a git checkout
if exist "%~dp0.git\" git -C "%~dp0." config core.hooksPath hooks

if not exist "%DEST%\" mkdir "%DEST%"
if not exist "%LIST%" (
    copy "%~dp0repos.example.txt" "%LIST%" >nul
    if errorlevel 1 (
        echo Could not create the repo list. Extract the whole zip first.
        pause
        exit /b 1
    )
    echo Add your repository URLs, save, and close Notepad.
    notepad "%LIST%"
)

:menu
cls
call :header
call :load
echo    !W!YOUR REPOSITORIES!R!
echo.
if "!count!"=="0" echo    No repositories yet. Press E to add some.
for /l %%n in (1,1,!count!) do (
    set "num=  %%n"
    set "pad=!name[%%n]!                                        "
    set "state=!Y!not downloaded!R!"
    if exist "!DEST!\!name[%%n]!\" set "state=!G!downloaded!R!"
    echo    !C!!num:~-3!!R!  !pad:~0,40! !state!
)
echo.
echo    !W!WHAT DO YOU WANT TO DO?!R!
echo.
echo      !C![D]!R!  Download or update repositories
echo      !C![C]!R!  Check repositories for updates
echo      !C![E]!R!  Edit repository list
echo      !C![U]!R!  Update EasyRepoPull itself
echo      !C![Q]!R!  Quit
echo.
set "key="
set /p "key=   Type a letter and press Enter: "
if /i "!key!"=="q" exit /b 0
if /i "!key!"=="u" goto selfupdate
if /i "!key!"=="e" (
    notepad "%LIST%"
    goto menu
)
set "act="
if /i "!key!"=="d" set "act=u"
if /i "!key!"=="c" set "act=c"
if not defined act goto menu
if "!count!"=="0" goto menu

echo.
echo    Which repositories? Type numbers like 1 3 or 2-4, or A for all.
set "sel="
set /p "sel=   Numbers: "
if not defined sel goto menu
if /i "!sel!"=="a" set "sel=1-!count!"

rem Only digits, spaces, commas and dashes are allowed
set "t=!sel!"
for %%c in (0 1 2 3 4 5 6 7 8 9 -) do if defined t set "t=!t:%%c=!"
if defined t set "t=!t:,=!"
if defined t set "t=!t: =!"
if defined t goto menu

for /f "delims==" %%v in ('set pick[ 2^>nul') do set "%%v="
for %%T in (!sel!) do for /f "tokens=1,2 delims=-" %%a in ("%%T") do (
    set "lo=%%a"
    set "hi=%%b"
    if not defined hi set "hi=%%a"
    if !hi! gtr !count! set "hi=!count!"
    for /l %%n in (!lo!,1,!hi!) do if %%n geq 1 set "pick[%%n]=1"
)
for /l %%n in (1,1,!count!) do if defined pick[%%n] call :process %%n
echo.
echo  !G!Finished.!R! Press any key to return to the menu.
pause >nul
goto menu

:load
for /f "delims==" %%v in ('set url[ 2^>nul') do set "%%v="
for /f "delims==" %%v in ('set name[ 2^>nul') do set "%%v="
set "count=0"
for /f "usebackq eol=# tokens=1,2" %%a in ("%LIST%") do (
    set "u=%%a"
    set "n=%%b"
    call :add
)
exit /b

:add
rem Skip lines that do not look like a URL or path
if "!u:/=!"=="!u!" if "!u:\=!"=="!u!" exit /b
if defined n goto add_store
set "rest=!u!"
:add_segment
for /f "tokens=1* delims=/\:" %%x in ("!rest!") do (
    set "n=%%x"
    set "rest=%%y"
)
if defined rest goto add_segment
if /i "!n:~-4!"==".git" set "n=!n:~0,-4!"
:add_store
if not defined n exit /b
if "!n!"=="." exit /b
if "!n!"==".." exit /b
if not "!n:\=!"=="!n!" exit /b
if not "!n:/=!"=="!n!" exit /b
set /a count+=1
set "url[!count!]=!u!"
set "name[!count!]=!n!"
exit /b

:process
set "u=!url[%1]!"
set "n=!name[%1]!"
set "dir=!DEST!\!n!"
set "ver=!DEST!\_versions\!n!.txt"
echo.
echo  !C!!n!!R!

rem Turn the URL into owner/repo
set "s=!u:*github.com=!"
if "!s!"=="!u!" goto notgithub
set "slug="
for /f "tokens=1,2 delims=/?#" %%a in ("!s:~1!") do (
    set "owner=%%a"
    set "repo=%%b"
    if defined repo set "slug=%%a/%%b"
)
if not defined slug goto notgithub
if /i "!slug:~-4!"==".git" set "slug=!slug:~0,-4!"

if exist "!dir!\.git\" (
    echo    !Y!SKIPPED: this is a Git folder from an older version. Move or delete it first.!R!
    exit /b
)
set "oldslug="
set "oldsha="
if exist "!ver!" for /f "usebackq tokens=1,2" %%a in ("!ver!") do (
    set "oldslug=%%a"
    set "oldsha=%%b"
)
if exist "!dir!\" if /i not "!oldslug!"=="!slug!" (
    echo    !Y!SKIPPED: this folder holds something else. It was left untouched.!R!
    exit /b
)

set "sha="
"%CURL%" -fsSL -H "Accept: application/vnd.github.sha" -o "!DEST!\_sha.txt" "https://api.github.com/repos/!slug!/commits/HEAD"
if not errorlevel 1 set /p sha=<"!DEST!\_sha.txt"
if exist "!DEST!\_sha.txt" del "!DEST!\_sha.txt"

if not exist "!dir!\" (
    if /i "!act!"=="c" (
        echo    Not downloaded yet.
        exit /b
    )
    goto download
)
if not defined sha if /i "!act!"=="c" (
    echo    !RED!Could not check. GitHub may be limiting requests, try again later.!R!
    exit /b
)
if "!sha!"=="!oldsha!" (
    echo    !G!Up to date.!R!
    exit /b
)
if /i "!act!"=="c" (
    echo    !Y!Update available.!R!
    exit /b
)

:download
set "work=!DEST!\_tmp"
if exist "!work!\" rmdir /s /q "!work!"
mkdir "!work!\x"
set "ref=HEAD"
if defined sha set "ref=!sha!"
echo    Downloading ZIP...
"%CURL%" -fL -# -o "!work!\repo.zip" "https://github.com/!slug!/archive/!ref!.zip"
if errorlevel 1 goto dlfail
"%TAR%" -xf "!work!\repo.zip" -C "!work!\x"
if errorlevel 1 goto dlfail
set "src="
for /d %%d in ("!work!\x\*") do set "src=%%d"
if not defined src goto dlfail

set "prev=!DEST!\_previous\!n!"
if exist "!dir!\" (
    if not exist "!DEST!\_previous\" mkdir "!DEST!\_previous"
    if exist "!prev!\" rmdir /s /q "!prev!"
    move "!dir!" "!prev!" >nul
)
if exist "!dir!\" (
    echo    !RED!Could not replace the folder. Close any program using it and retry.!R!
    goto cleanup
)
move "!src!" "!dir!" >nul
if errorlevel 1 (
    if exist "!prev!\" move "!prev!" "!dir!" >nul
    goto dlfail
)
if not exist "!DEST!\_versions\" mkdir "!DEST!\_versions"
if not defined sha set "sha=unknown"
>"!ver!" echo !slug! !sha!
echo    !G!Done: !dir!!R!
goto cleanup

:dlfail
echo    !RED!FAILED to download. Check the URL. Only public, non-empty repos work.!R!

:cleanup
if exist "!work!\" rmdir /s /q "!work!"
exit /b

:notgithub
echo    !RED!SKIPPED: only github.com URLs are supported.!R!
exit /b

:toosold
echo This tool needs curl and tar, included in Windows 10 version 1803 and newer.
pause
exit /b 1

:header
echo.
echo  !C!==========================================================!R!
echo    !W!EasyRepoPull!R!   !D!download and update your repositories!R!
echo  !C!==========================================================!R!
echo.
exit /b

rem Reached with goto only: after files change, cmd must not read on
:selfupdate
cls
call :header
echo    Checking for a new version of EasyRepoPull...
if exist "%~dp0.git\" (
    echo    This folder is a Git checkout. Update it with git pull.
    goto selfdone
)
set "TMPD=%TEMP%\EasyRepoPull-update-%RANDOM%%RANDOM%"
mkdir "!TMPD!\x"
"%CURL%" -fsSL -o "!TMPD!\tool.zip" "%TOOL_URL%"
if errorlevel 1 goto selffail
"%TAR%" -xf "!TMPD!\tool.zip" -C "!TMPD!\x"
if errorlevel 1 goto selffail
set "SRC="
for /d %%d in ("!TMPD!\x\*") do set "SRC=%%d"
if not exist "!SRC!\EasyRepoPull.bat" goto selffail
set "changed="
for %%f in (%TOOL_FILES%) do if exist "!SRC!\%%f" (
    fc /b "!SRC!\%%f" "%~dp0%%f" >nul 2>&1
    if errorlevel 1 set "changed=1"
)
if not defined changed goto selfcurrent
call :confirm
if /i not "!ok!"=="y" goto selfdone
(
    if not exist "%~dp0hooks\" mkdir "%~dp0hooks"
    set "failed="
    for %%f in (%TOOL_FILES%) do if exist "!SRC!\%%f" (
        copy /y "!SRC!\%%f" "%~dp0%%f" >nul
        if errorlevel 1 set "failed=1"
    )
    rmdir /s /q "!TMPD!"
    if defined failed (
        echo    !RED!Update incomplete. Download the tool again.!R!
        pause
    )
    start "" cmd /c call "%~f0"
    exit /b
)

:confirm
echo    !Y!A new version is available.!R! Your repository list is kept.
set "ok="
set /p "ok= Install it now? Y/N: "
exit /b

:selfcurrent
echo    !G!You have the latest version.!R!
goto selfdone

:selffail
echo    !RED!Could not check for updates. See any message above.!R!

:selfdone
if defined TMPD if exist "!TMPD!\" rmdir /s /q "!TMPD!"
set "TMPD="
echo.
pause
goto menu
