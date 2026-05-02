@echo off
REM ==========================================
REM  TV Globo Brasília FFmpeg Converter
REM  Autor: André Filipe Carvalho
REM  Email: andre.fcarvalho@g.globo
REM  Analista Plataforma Produção I
REM  Plataforma de Produção - TV Globo Brasília
REM ==========================================

setlocal EnableExtensions EnableDelayedExpansion

set "BASE=%~dp0"
set "ENTRADA=%BASE%Converter"
set "SAIDA=%BASE%Convertido"
set "PROCESSADOS=%BASE%Processados"
set "ERRO=%BASE%Erro"
set "FFMPEG=%BASE%ffmpeg\bin\ffmpeg.exe"
set "LOGDIR=%BASE%Logs"

set "RUNNING_FILE=%BASE%running.txt"
set "PROCESSING_FILE=%BASE%processing.txt"
set "LAST_ERROR_FILE=%BASE%last_error.txt"
set "WATCHLOG=%LOGDIR%\watchfolder.log"

if not exist "%ENTRADA%" mkdir "%ENTRADA%"
if not exist "%SAIDA%" mkdir "%SAIDA%"
if not exist "%PROCESSADOS%" mkdir "%PROCESSADOS%"
if not exist "%ERRO%" mkdir "%ERRO%"
if not exist "%LOGDIR%" mkdir "%LOGDIR%"

if not exist "%FFMPEG%" (
    echo ERRO: ffmpeg nao encontrado em "%FFMPEG%"
    >> "%WATCHLOG%" echo [%date% %time%] ERRO: ffmpeg nao encontrado
    > "%LAST_ERROR_FILE%" echo ffmpeg nao encontrado
    exit /b 1
)

echo RUNNING > "%RUNNING_FILE%"
if exist "%PROCESSING_FILE%" del "%PROCESSING_FILE%" >nul 2>&1
if exist "%LAST_ERROR_FILE%" del "%LAST_ERROR_FILE%" >nul 2>&1

echo.
echo ==========================================
echo   TV Globo Brasília FFmpeg Converter
echo ==========================================
echo Monitorando: "%ENTRADA%"
echo Saida:       "%SAIDA%"
echo.
>> "%WATCHLOG%" echo [%date% %time%] Watchfolder iniciado

:LOOP
if not exist "%RUNNING_FILE%" goto END

for %%F in ("%ENTRADA%\*.*") do (
    if exist "%%~fF" (
        set "EXT=%%~xF"
        set "VALID=0"

        if /I "!EXT!"==".mp4"  set "VALID=1"
        if /I "!EXT!"==".mov"  set "VALID=1"
        if /I "!EXT!"==".avi"  set "VALID=1"
        if /I "!EXT!"==".mkv"  set "VALID=1"
        if /I "!EXT!"==".mxf"  set "VALID=1"
        if /I "!EXT!"==".mpg"  set "VALID=1"
        if /I "!EXT!"==".mpeg" set "VALID=1"
        if /I "!EXT!"==".mts"  set "VALID=1"
        if /I "!EXT!"==".m2ts" set "VALID=1"
        if /I "!EXT!"==".ts"   set "VALID=1"
        if /I "!EXT!"==".m4v"  set "VALID=1"
        if /I "!EXT!"==".wmv"  set "VALID=1"
        if /I "!EXT!"==".webm" set "VALID=1"

        if "!VALID!"=="1" (
            set "INPUT=%%~fF"
            set "NAME=%%~nF"
            set "FILENAME=%%~nxF"
            goto PROCESS
        )
    )
)

timeout /t 2 /nobreak >nul
goto LOOP

:PROCESS
echo.
echo Processando: %FILENAME%
>> "%WATCHLOG%" echo [%date% %time%] Processando "%FILENAME%"
> "%PROCESSING_FILE%" echo %FILENAME%

set "TEMP_OUTPUT=%SAIDA%\%NAME%_1080p29_h264.tmp.mp4"
set "FINAL_OUTPUT=%SAIDA%\%NAME%_1080p29_h264.mp4"
set "FILELOG=%LOGDIR%\%NAME%.log"

if exist "%TEMP_OUTPUT%" del "%TEMP_OUTPUT%" >nul 2>&1
if exist "%FILELOG%" del "%FILELOG%" >nul 2>&1

echo Iniciando ffmpeg...
>> "%WATCHLOG%" echo [%date% %time%] Iniciando ffmpeg

(
  "%FFMPEG%" -y -hide_banner -i "%INPUT%" ^
  -map 0:v:0 -map 0:a? ^
  -map_metadata -1 ^
  -vf "scale=1920:1080:force_original_aspect_ratio=decrease,pad=1920:1080:(ow-iw)/2:(oh-ih)/2,setsar=1" ^
  -c:v libx264 ^
  -preset medium ^
  -pix_fmt yuv420p ^
  -r 30000/1001 ^
  -c:a copy ^
  -movflags +faststart ^
  "%TEMP_OUTPUT%"
) > "%FILELOG%" 2>&1

set "FFERR=%ERRORLEVEL%"
set "OUTSIZE=0"
if exist "%TEMP_OUTPUT%" for %%A in ("%TEMP_OUTPUT%") do set "OUTSIZE=%%~zA"

if not "%FFERR%"=="0" goto FFMPEG_ERROR
if not exist "%TEMP_OUTPUT%" goto FFMPEG_ERROR
if "%OUTSIZE%"=="0" goto FFMPEG_ERROR

if exist "%FINAL_OUTPUT%" del "%FINAL_OUTPUT%" >nul 2>&1
ren "%TEMP_OUTPUT%" "%NAME%_1080p29_h264.mp4"
move "%INPUT%" "%PROCESSADOS%\" >nul

if exist "%LAST_ERROR_FILE%" del "%LAST_ERROR_FILE%" >nul 2>&1
if exist "%PROCESSING_FILE%" del "%PROCESSING_FILE%" >nul 2>&1

echo OK: %FILENAME%
>> "%WATCHLOG%" echo [%date% %time%] OK: "%FILENAME%"
goto LOOP

:FFMPEG_ERROR
echo ERRO: %FILENAME%
>> "%WATCHLOG%" echo [%date% %time%] ERRO: "%FILENAME%"
> "%LAST_ERROR_FILE%" echo %FILENAME%

if exist "%TEMP_OUTPUT%" del "%TEMP_OUTPUT%" >nul 2>&1
move "%INPUT%" "%ERRO%\" >nul

if exist "%PROCESSING_FILE%" del "%PROCESSING_FILE%" >nul 2>&1
goto LOOP

:END
if exist "%PROCESSING_FILE%" del "%PROCESSING_FILE%" >nul 2>&1
if exist "%RUNNING_FILE%" del "%RUNNING_FILE%" >nul 2>&1
>> "%WATCHLOG%" echo [%date% %time%] Watchfolder finalizado

echo Finalizado.
exit /b 0