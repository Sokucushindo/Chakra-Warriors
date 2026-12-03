@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d "D:\Naruto 3D Game\native"
python -m SCons platform=windows target=template_debug custom_api_file=extension_api.json -j11 > build_log.txt 2>&1
echo EXIT_DEBUG %ERRORLEVEL% >> build_log.txt
python -m SCons platform=windows target=template_release custom_api_file=extension_api.json -j11 >> build_log.txt 2>&1
echo EXIT_RELEASE %ERRORLEVEL% >> build_log.txt
