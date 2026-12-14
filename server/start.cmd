@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul

REM ============================================================
REM  Love Stars - local backend
REM  Starts PostgreSQL (port 5433) if needed, then the API server.
REM  Keep REM lines ASCII-only: full-width punctuation breaks the
REM  parser under chcp 65001.
REM ============================================================

set "PG_BIN=D:\learn\pgsql\pgsql\bin"
set "PG_DATA=D:\learn\pgdata"
set "PG_PORT=5433"

echo ============================================
echo   Love Stars - Backend
echo ============================================
echo.

REM ---------- 1. make sure PostgreSQL is running ----------
powershell -NoProfile -Command "if (Get-NetTCPConnection -LocalPort %PG_PORT% -State Listen -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }"
if errorlevel 1 (
  echo [..] Starting PostgreSQL...
  powershell -NoProfile -Command "Start-Process -FilePath '%PG_BIN%\postgres.exe' -ArgumentList '-D','%PG_DATA%','-p','%PG_PORT%' -WindowStyle Hidden -RedirectStandardError '%PG_DATA%\err.log' -RedirectStandardOutput '%PG_DATA%\out.log'"

  REM wait up to 20s
  set /a TRY=0
  :waitdb
  powershell -NoProfile -Command "Start-Sleep -Milliseconds 800" >nul
  powershell -NoProfile -Command "if (Get-NetTCPConnection -LocalPort %PG_PORT% -State Listen -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }"
  if errorlevel 1 (
    set /a TRY+=1
    if !TRY! lss 25 goto waitdb
    echo [X] Database failed to start. Check %PG_DATA%\err.log
    pause
    exit /b 1
  )
  echo [OK] PostgreSQL started
) else (
  echo [OK] PostgreSQL already running
)
echo.

REM ---------- 2. start the API ----------
REM DATABASE_URL / PORT / accounts / JWT_SECRET all come from server\.env
REM (dotenv loads it). Explicit environment variables win over .env.
if not defined DATABASE_URL set "DATABASE_URL=postgresql://postgres@127.0.0.1:5433/love_stars?schema=public"
if not defined PORT set "PORT=3000"

if not exist "dist\src\main.js" (
  echo [X] dist\src\main.js not found. Compile first:
  echo     cd server ^&^& npx tsc -p tsconfig.json
  pause
  exit /b 1
)

echo [..] Starting API server...
echo.
echo   API:  http://127.0.0.1:%PORT%/api/v1
echo   WS:   ws://127.0.0.1:%PORT%/ws?token=ACCESS_TOKEN
echo.
echo   Accounts: read from server\.env
echo     ^(USER_A_USERNAME / USER_B_USERNAME^)
echo.
echo   Press Ctrl+C to stop
echo ============================================
echo.

node dist\src\main.js

endlocal