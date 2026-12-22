@echo off
rem Mo Nhe Tenh PC. Windows se hoi quyen Quan tri vi can de don dep he thong.
powershell -NoProfile -WindowStyle Hidden -Command "Start-Process powershell -Verb RunAs -WindowStyle Hidden -ArgumentList '-NoProfile -STA -ExecutionPolicy Bypass -File \"%~dp0NheTenhPC.ps1\"'"
