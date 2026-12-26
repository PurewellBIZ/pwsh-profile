# PWSH-Profile

Windows와 PowerShell용 유틸리티 스크립트다.

## 주요 구성

- 스케줄러에서 직접 호출할 관리 함수를 정의한다.

## 설치

```pwsh
pwsh -ExecutionPolicy ByPass -c "irm https://raw.githubusercontent.com/PurewellBIZ/pwsh-profile/main/install.ps1 | iex"
```

설치 후에는 Documents\PowerShell\Modules\PWSHProfile\<버전> 위치에 모듈을 배치한다. 새 세션에서 Import-Module PWSHProfile를 실행하거나 PowerShell 자동 로딩으로 함수를 바로 사용한다.

## 빌드

NSIS를 설치한 뒤 저장소 루트에서 빌드한다. 버전을 생략하면 `src/PWSHProfile.psd1`의 현재 버전을 사용한다.

```powershell
winget install NSIS.NSIS
pwsh -File .\build.ps1 -Version 1.0.3
```

빌드 결과는 `dist\PWSHProfile-1.0.3-setup.exe`에 생성한다. NSIS 컴파일러가 PATH에 없으면 경로를 직접 지정한다.

```powershell
pwsh -File .\build.ps1 -NsisPath 'C:\Program Files (x86)\NSIS\makensis.exe'
```

`install.nsi`를 직접 빌드할 때는 다음 명령을 사용한다.

```powershell
makensis.exe /DAPPVERSION=1.0.3 /DOUTPUT_FILE=dist\PWSHProfile-1.0.3-setup.exe .\install.nsi
```

소스 코드 구조는 다음과 같다.

- install.ps1 : 설치 스크립트
- src/PWSHProfile.psm1 : 모듈 본문
- src/PWSHProfile.psd1 : 모듈 매니페스트
- src/Functions/ : 보조 구현 스크립트

## 제공되는 함수

### Clear-Trash

휴지통을 강제로 비우고 Clear-AllHistory를 호출해 PowerShell 기록도 함께 삭제한다.

### Clear-AllHistory

PowerShell 히스토리, PSReadLine 히스토리 파일, Windows 탐색기 TypedPaths 레지스트리 항목을 제거한다.

### Clear-Temp

`%TEMP%` 디렉터리의 파일과 하위 폴더를 관리자 권한으로 삭제를 시도한다. 다른 프로세스가 사용하는 항목은 오류 없이 건너뛴다.

### New-Symlink

심볼릭 링크를 생성한다.

```powershell
New-Symlink -source <원본경로> -target <링크경로>
```

### Get-WakeArmedDevices

현재 대기 모드 해제 기능이 활성화된 장치 목록을 조회한다.

### Get-LastWakeEvent

마지막으로 대기 모드 해제를 발생시킨 장치나 이벤트를 조회한다.

### Enable-WakeOnDevice

지정한 장치에서 대기 모드 해제를 활성화한다.

### Disable-WakeOnDevice

지정한 장치나 all 인수로 모든 장치의 대기 모드 해제를 비활성화한다.

### Reset-DesktopIni

지정한 폴더의 desktop.ini 파일을 안전하게 백업하고 정제한 뒤, Windows 탐색기에서 올바르게 동작하는 형식으로 재작성한다.

### Print-InkLines

기본 프린터에 청록, 자홍, 노랑, 검정 줄무늬를 한 장 출력한다.

```powershell
Print-InkLines
```

컬러 출력을 지원하는 기본 프린터가 필요하다. 색상은 프린터 드라이버가 변환하므로 각 잉크의 개별 분사를 보장하지 않으며, 막힘 예방 효과도 보장하지 않는다.

### ConvertTo-ICO

이미지 파일을 .ico로 변환한다. ImageMagick의 magick 7 이상을 설치해야 한다.

```powershell
winget install ImageMagick.ImageMagick
```

```powershell
ConvertTo-ICO -InputPath .\icon.png -OutputPath .\icon.ico
```

### New-IconLibrary

폴더 안의 .ico 파일을 이름순(ABC순)으로 정렬해 하나의 리소스 전용 DLL로 묶는다.

정렬한 목록의 첫 번째 아이콘이 DLL의 기본 아이콘(인덱스 0)이다.

DotNET SDK만 있으면 동작한다.

```powershell
winget install Microsoft.DotNet.SDK.10
```

```powershell
New-IconLibrary -IconFolder .\icons -OutputDllPath .\icon.dll -Force
```

- -Force : 출력 경로에 dll이 이미 있어도 덮어쓴다(없으면 기본적으로 오류가 발생한다).
- -ForceRebuildTool : 내부적으로 사용하는 리소스 빌더 도구(%LOCALAPPDATA%\IconLibraryTool에 캐시됨)를 강제로 다시 빌드한다.

## 예약 작업으로 사용하기

PowerShell 스케줄러에서 이 프로필을 불러와 함수를 실행하려면 다음처럼 설정한다.

- 명령어: pwsh.exe
- 인수: -ExecutionPolicy Bypass -Command ". $PROFILE; <함수이름>"

예:

```powershell
pwsh.exe -ExecutionPolicy Bypass -Command ". $PROFILE; Clear-Trash"
```

### 매일 대기 모드 해제 비활성화

관리자 권한 PowerShell에서 다음을 실행하면 매일 18부터 유휴 상태를 기다렸다가 모든 장치의 대기 모드 해제를 비활성화한다. 5분 동안 입력이 없으면 유휴 상태로 판단하고, 최대 23시간 기다린다. `-WindowStyle Hidden`으로 작업 창을 숨기며 `WakeToRun`을 설정하지 않아 컴퓨터를 깨우지 않는다.

```powershell
$action = New-ScheduledTaskAction -Execute (Get-Command pwsh -ErrorAction Stop).Source `
  -Argument '-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -Command "Import-Module PWSHProfile; Disable-WakeOnDevice all"'
$trigger = New-ScheduledTaskTrigger -Daily -At '18:00'
$settings = New-ScheduledTaskSettingsSet -RunOnlyIfIdle `
  -IdleDuration (New-TimeSpan -Minutes 5) `
  -IdleWaitTimeout (New-TimeSpan -Hours 23) `
  -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
  -DontStopOnIdleEnd
$principal = New-ScheduledTaskPrincipal -UserId ([Security.Principal.WindowsIdentity]::GetCurrent().Name) `
  -LogonType Interactive -RunLevel Highest
Register-ScheduledTask -TaskName 'Disable-WakeOnDevice' -Action $action -Trigger $trigger `
  -Settings $settings -Principal $principal
```

`all`은 현재 대기 모드 해제가 활성화된 모든 장치를 대상으로 한다. PC가 꺼져 있으면 켠 뒤 유휴 상태가 되었을 때 놓친 작업을 한 번 실행한다. 유휴 상태가 되기 전에 최대 대기 시간이 지나면 해당 회차를 건너뛴다. 이 작업은 등록한 계정이 로그인한 동안 실행한다.

### 매주 토요일 잉크 줄무늬 출력

모듈을 설치하고 기본 컬러 프린터를 설정한 계정으로 PowerShell에서 다음을 실행한다.

```powershell
$action = New-ScheduledTaskAction -Execute (Get-Command pwsh -ErrorAction Stop).Source `
  -Argument '-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$ErrorActionPreference = ''Stop''; Import-Module PWSHProfile; Print-InkLines"'
$trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Saturday -At '06:00'
$settings = New-ScheduledTaskSettingsSet -WakeToRun
$principal = New-ScheduledTaskPrincipal -UserId ([Security.Principal.WindowsIdentity]::GetCurrent().Name) -LogonType Interactive
Register-ScheduledTask -TaskName 'Print-InkLines' -Action $action -Trigger $trigger -Settings $settings -Principal $principal
```

AC 전원에서 절전 해제 타이머를 활성화하려면 관리자 권한 PowerShell에서 다음을 실행한다.

```powershell
powercfg /setacvalueindex scheme_current sub_sleep rtcwake 1
powercfg /setactive scheme_current
```

설정은 다음 명령으로 확인한다. `RTCWAKE`의 `현재 AC 전원 설정 색인`이 `0x00000001`이면 활성화된 상태다.

```powershell
powercfg /query scheme_current sub_sleep
```

매주 토요일 오전 6시에 절전 상태에서 컴퓨터를 깨워 출력한다. 이 작업은 해당 계정의 로그인 상태가 필요하며 잠금 화면에서도 실행할 수 있다. Windows 전원 설정에서 절전 모드 해제 타이머를 허용하고, 프린터의 전원과 연결을 유지해야 한다. 배터리 사용 중에는 기본 설정에 따라 작업을 시작하지 않는다.

완전히 종료한 컴퓨터는 이 설정만으로 켤 수 없다. 종료 상태에서 자동으로 켜려면 기기의 BIOS/UEFI에서 별도로 예약 전원 켜기를 지원하고 설정해야 한다. 절전 해제와 출력은 하드웨어 및 프린터 상태에 따라 달라진다.
