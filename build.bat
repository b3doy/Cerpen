@echo off
REM Build script for Bedoy Writes Hugo blog
REM Usage: build.bat [serve|build|clean]

set HUGO_CMD=hugo
set CONFIG=hugo.toml

if "%1"=="" goto :build

if "%1"=="serve" goto :serve
if "%1"=="build" goto :build
if "%1"=="clean" goto :clean
if "%1"=="new" goto :new

:serve
echo Starting Hugo development server...
%HUGO_CMD% server --config %CONFIG% --buildDrafts --buildFuture -D
goto :eof

:build
echo Building production site...
%HUGO_CMD% --config %CONFIG% --minify --gc
echo.
echo Build complete! Output in ./public/
echo Deploy to GitHub Pages: push ./public/ to gh-pages branch
goto :eof

:clean
echo Cleaning build artifacts...
if exist public rmdir /s /q public
if exist resources rmdir /s /q resources
echo Clean complete.
goto :eof

:new
if "%2"=="" (
  echo Usage: build.bat new [buku|cerpen|prosa] "Judul Post"
  goto :eof
)
echo Creating new post: %2 in section %3...
%HUGO_CMD% new %2/%3.md --config %CONFIG%
goto :eof

:build
echo Building production site...
%HUGO_CMD% --config %CONFIG% --minify --gc
echo.
echo Build complete! Output in ./public/
goto :eof