@echo off
setlocal EnableExtensions EnableDelayedExpansion
title EasyRepoPull

set "TOOL_URL=https://github.com/mithraskuipers/EasyRepoPull.git"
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

where git >nul 2>&1
if errorlevel 1 (
    echo Git was not found. Install Git for Windows and reopen this script.
    pause
    exit /b 1
)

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
    if exist "!DEST!\!name[%%n]!\.git\" set "state=!G!downloaded!R!"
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
echo.
echo  !C!!n!!R!
if exist "!dir!\.git\" goto existing
if /i "!act!"=="c" (
    echo    Not downloaded yet.
    exit /b
)
echo    Downloading...
git clone -c core.longpaths=true -- "!u!" "!dir!"
if errorlevel 1 if not exist "!dir!\.git\" (
    echo    !RED!FAILED to download. See the git message above.!R!
    exit /b
)
call :checkout
if not errorlevel 1 echo    !G!Downloaded to !dir!!R!
exit /b

rem Make sure files are really there, not only the hidden .git folder
:checkout
set "hasfiles="
for /f "delims=" %%x in ('dir /b /a "!dir!"') do if /i not "%%x"==".git" set "hasfiles=1"
if defined hasfiles exit /b 0
set "branch="
git -C "!dir!" rev-parse --quiet --verify HEAD >nul 2>&1
if not errorlevel 1 set "branch=HEAD"
if not defined branch for /f "delims=" %%b in ('git -C "!dir!" for-each-ref "--format=%%(refname:strip=3)" refs/remotes/origin') do (
    if not "%%b"=="HEAD" if not defined branch set "branch=%%b"
    if "%%b"=="master" set "branch=master"
    if "%%b"=="main" set "branch=main"
)
if not defined branch (
    echo    !Y!This repository is empty on the server. There are no files to download.!R!
    exit /b 1
)
git -C "!dir!" checkout --force --quiet "!branch!"
if errorlevel 1 (
    echo    !RED!FAILED to create the files. See the git message above.!R!
    exit /b 1
)
exit /b 0

:existing
set "origin="
for /f "delims=" %%o in ('git -C "!dir!" config --get remote.origin.url 2^>nul') do set "origin=%%o"
if /i not "!origin!"=="!u!" (
    echo    !Y!SKIPPED: this folder was cloned from a different URL.!R!
    echo    Add a unique folder name after the URL in your list.
    exit /b
)
git -C "!dir!" fetch --prune --quiet
if errorlevel 1 (
    echo    !RED!FAILED to check. See the git message above.!R!
    exit /b
)
if /i "!act!"=="u" (
    call :checkout
    if errorlevel 1 exit /b
)
set "ahead="
set "behind="
for /f "tokens=1,2" %%a in ('git -C "!dir!" rev-list --left-right --count "HEAD...@{u}" 2^>nul') do (
    set "ahead=%%a"
    set "behind=%%b"
)
if not defined behind (
    echo    Nothing to compare: empty repo or no upstream branch.
    exit /b
)
if "!behind!"=="0" (
    echo    !G!Up to date. Local commits not pushed: !ahead!!R!
    exit /b
)
echo    !Y!Update available. New commits: !behind!!R!
if /i "!act!"=="c" exit /b
if not "!ahead!"=="0" (
    echo    !Y!SKIPPED: local and remote have diverged. Resolve this manually.!R!
    exit /b
)
git -C "!dir!" merge --ff-only --quiet "@{u}"
if errorlevel 1 (echo    !RED!FAILED to update. Local changes are left untouched.!R!) else echo    !G!Updated.!R!
exit /b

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
set "GIT_TERMINAL_PROMPT=0"
set "GCM_INTERACTIVE=never"
if exist "%~dp0.git\" goto selfgit

set "TMPD=%TEMP%\EasyRepoPull-update-%RANDOM%%RANDOM%"
git clone --depth 1 --quiet "%TOOL_URL%" "!TMPD!"
if errorlevel 1 goto selffail
if not exist "!TMPD!\EasyRepoPull.bat" goto selffail
set "changed="
for %%f in (%TOOL_FILES%) do if exist "!TMPD!\%%f" (
    fc /b "!TMPD!\%%f" "%~dp0%%f" >nul 2>&1
    if errorlevel 1 set "changed=1"
)
if not defined changed goto selfcurrent
call :confirm
if /i not "!ok!"=="y" goto selfdone
(
    if not exist "%~dp0hooks\" mkdir "%~dp0hooks"
    set "failed="
    for %%f in (%TOOL_FILES%) do if exist "!TMPD!\%%f" (
        copy /y "!TMPD!\%%f" "%~dp0%%f" >nul
        if errorlevel 1 set "failed=1"
    )
    rmdir /s /q "!TMPD!"
    if defined failed (
        echo    !RED!Update incomplete. Download the tool again.!R!
        pause
    )
    set "GIT_TERMINAL_PROMPT="
    set "GCM_INTERACTIVE="
    start "" cmd /c call "%~f0"
    exit /b
)

:selfgit
git -C "%~dp0." fetch --quiet
if errorlevel 1 goto selffail
set "behind="
for /f %%a in ('git -C "%~dp0." rev-list --count "HEAD..@{u}" 2^>nul') do set "behind=%%a"
if not defined behind goto selffail
if "!behind!"=="0" goto selfcurrent
call :confirm
if /i not "!ok!"=="y" goto selfdone
(
    git -C "%~dp0." merge --ff-only --quiet "@{u}"
    if errorlevel 1 (
        echo    !RED!Update failed. Local changes are left untouched.!R!
        pause
    )
    set "GIT_TERMINAL_PROMPT="
    set "GCM_INTERACTIVE="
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
set "GIT_TERMINAL_PROMPT="
set "GCM_INTERACTIVE="
echo.
pause
goto menu
