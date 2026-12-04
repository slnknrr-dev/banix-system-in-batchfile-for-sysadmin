@rem batget([-y] [-L lang] [-i] command [id...]): N in env:ERRORLEVEL
@rem   findShowInstallAndRemoveBanixPackages(options, command, ids)
:batget
@set ".bg.cp0="
@for /f "tokens=2 delims=:" %%C in ('@call "%SystemRoot%\System32\chcp.com" 2^>NUL') do @for /f "tokens=1 delims=. " %%N in ("%%C") do @set ".bg.cp0=%%N"
  @if "%.bg.cp0%" == "65001" (@set ".bg.cp0=")
  @if defined .bg.cp0 (@"%SystemRoot%\System32\chcp.com" 65001 >NUL&@set ".argp.onexit=%SystemRoot%\System32\chcp.com %.bg.cp0%")
@set ".argp.code=2"&@set ".bg.yes="&@set ".bg.lang="&@set ".bg.inst="
@goto .argp.parse

@rem arg: -y --yes
:arg[-y][--yes]
@set ".bg.yes=1"&@goto .argp.next

@rem arg: -L --lang
:arg[-L][--lang]
@set ".argp.ret=bg.lang.opt"&@goto .argp.take
  :bg.lang.opt
  @if defined .argp.end (@goto .argp.need)
@set .bg.lang=%.argp.e%
@goto .argp.next

@rem arg: -i --installed
:arg[-i][--installed]
@set ".bg.inst=1"&@goto .argp.next

@rem arg: -h --help
:arg[-h][--help]
@echo Usage: %~n0 [-y] [-L lang] COMMAND [ID...]
@echo Find, show, install and remove banix packages.
@echo(
@echo   update            read the package lists again
@echo   search [WORD...]  packages whose id or description has every WORD
@echo   show ID...        description, fields and where the package comes from
@echo   install ID...     install packages and what they depend on
@echo   remove ID...      remove installed packages
@echo   list [-i]         every package, or with -i only the installed ones
@echo(
@echo   -y, --yes         answer yes to every question
@echo   -L, --lang CODE   language of descriptions, such as en or ru; by default
@echo                     the Windows display language (PowerShell), else the
@echo                     console code page (chcp), else English
@echo   -h, --help        display this help and exit
@echo       --version     output version information and exit
@echo(
@echo A description in language xx comes from README_XX.md of the package,
@echo else from README.md. Lists live in .var\batget, settings in .ini\batget.ini.
@call :bg.cp.back&@set ".bg.yes="&@set ".bg.lang="&@set ".bg.inst="&@goto .argp.stop

@rem arg: --version
:arg[--version]
@echo %~n0 (banix) 0.1.5
@call :bg.cp.back&@set ".bg.yes="&@set ".bg.lang="&@set ".bg.inst="&@goto .argp.stop

@rem main(): N in env:ERRORLEVEL
@rem   runCommand()
:main
@set ".bg.rc=0"&@set ".bg.err="&@set ".bg.cmd="&@set ".bg.self="
@for /f "tokens=1* delims==" %%A in ('@set argv[1] 2^>NUL') do @if "%%A" == "argv[1]" @set ".bg.cmd=%%B"
  @if NOT defined .bg.cmd (@set ".bg.err=a command is required"&@set ".bg.rc=2"&@goto main.fail)
@call :bg.init
  @if defined .bg.err (@goto main.fail)
@call :bg.ids
  @if defined .bg.err (@set ".bg.rc=2"&@goto main.fail)
@for %%C in (update search show install remove list) do @if /i "%.bg.cmd%" == "%%C" @goto main.%%C
@set ".bg.err=unknown command '%.bg.cmd%'"&@set ".bg.rc=2"&@goto main.fail
  :main.update
@call :bg.update
@goto main.done
  :main.search
@call :bg.need.lists
  @if NOT defined .bg.err (@call :bg.search)
@goto main.done
  :main.list
@call :bg.need.lists
  @if NOT defined .bg.err (@call :bg.list)
@goto main.done
  :main.show
  @if NOT defined .bg.ids (@set ".bg.err=show needs a package id"&@set ".bg.rc=2"&@goto main.fail)
@call :bg.need.lists
  @if NOT defined .bg.err (@for %%I in (%.bg.ids%) do @call :bg.show %%I)
@goto main.done
  :main.install
  @if NOT defined .bg.ids (@set ".bg.err=install needs a package id"&@set ".bg.rc=2"&@goto main.fail)
@call :bg.need.lists
  @if NOT defined .bg.err (@call :bg.install)
@goto main.done
  :main.remove
  @if NOT defined .bg.ids (@set ".bg.err=remove needs a package id"&@set ".bg.rc=2"&@goto main.fail)
@call :bg.remove
  :main.done
  @if defined .bg.err (@goto main.fail)
@goto main.end
  :main.fail
  @if "%.bg.rc%" == "0" (@set ".bg.rc=1")
@for /f "delims=" %%E in ("%.bg.err%") do @echo(%~n0: %%E>&2
  @if "%.bg.rc%" == "2" (@echo(Try '%~n0 --help' for more information.>&2)
  :main.end
@call :bg.cp.back
  @if defined .bg.tmp (@rd /s /q "%.bg.tmp%" >NUL 2>NUL)
@set "ERRORLEVEL=%.bg.rc%"
@if defined .bg.self @call :bg.clean&@copy /y "%.bg.self%" "%.bg.me%" >NUL&@del "%.bg.self%" >NUL 2>NUL&@exit /b 0
@call :bg.clean&@goto .std.err.out

@rem bg.cpBack(): void
@rem   restoreConsoleCodePage()
:bg.cp.back
  @if defined .bg.cp0 (@"%SystemRoot%\System32\chcp.com" %.bg.cp0% >NUL)
@set ".bg.cp0="
@goto :eof

@rem bg.init(): void in env:.bg.root .bg.var .bg.lists .bg.tmp .bg.net .bg.lang .bg.LANG
@rem   findRootSettingsFetcherAndLanguage()
:bg.init
@for %%D in ("%~dp0.") do @set ".bg.here=%%~nxD"
@set ".bg.root=%~dp0."
  @if /i "%.bg.here%" == ".babin" (@set ".bg.root=%~dp0..")
  @if /i "%.bg.here%" == "banix" (@set ".bg.root=%~dp0..\..")
  @if defined BANIX_ROOT (@set ".bg.root=%BANIX_ROOT%")
@for %%R in ("%.bg.root%") do @set ".bg.root=%%~fR"
@set ".bg.me=%~f0"
  @if NOT exist "%~f0" (@for %%E in (.bat .cmd) do @if exist "%~f0%%E" @set ".bg.me=%~f0%%E")
@set ".bg.var=%.bg.root%\.var\batget"&@set ".bg.lists=%.bg.root%\.var\batget\lists"
@set ".bg.status=%.bg.root%\.var\batget\status.db"&@set ".bg.tmp=%.bg.root%\.var\batget\tmp"
@set ".bg.owners=slnknrr-dev"&@set ".bg.index=https://raw.githubusercontent.com/slnknrr-dev/batget-batchfile-repos/HEAD"
  @if exist "%.bg.root%\.ini\batget.ini" (@for /f "usebackq eol=# tokens=1* delims==" %%A in ("%.bg.root%\.ini\batget.ini") do @set ".bg.ini.%%A=%%B")
  @if defined .bg.ini.owners (@set ".bg.owners=%.bg.ini.owners%")
  @if defined .bg.ini.index (@set ".bg.index=%.bg.ini.index%")
@set ".bg.curl=%SystemRoot%\System32\curl.exe"&@set ".bg.psx=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
  @if NOT exist "%.bg.curl%" (@set ".bg.curl=")
  @if NOT exist "%.bg.psx%" (@set ".bg.psx=")
  @if NOT defined .bg.curl @if NOT defined .bg.psx (@set ".bg.err=curl.exe or PowerShell is needed to download"&@set ".bg.rc=3"&@goto :eof)
@md "%.bg.lists%" >NUL 2>NUL&@md "%.bg.var%\info" >NUL 2>NUL
  @if NOT exist "%.bg.status%" (@type NUL >"%.bg.status%")
  @if NOT defined .bg.lang (@set ".bg.lang=%BATGET_LANG%")
  @if NOT defined .bg.lang (@call :bg.lang.detect)
@for /f "tokens=1 delims=-_." %%L in ("%.bg.lang%") do @set ".bg.lang=%%L"
@for %%C in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do @call set ".bg.lang=%%.bg.lang:%%C=%%C%%"
@set ".bg.LANG=%.bg.lang%"
@for %%C in (A B C D E F G H I J K L M N O P Q R S T U V W X Y Z) do @call set ".bg.LANG=%%.bg.LANG:%%C=%%C%%"
@set ".bg.loc=README_%.bg.LANG%.md"
  @if /i "%.bg.lang%" == "en" (@set ".bg.loc=")
@goto :eof

@rem bg.langDetect(): S in env:.bg.lang
@rem   displayLanguageFromPowerShellElseCodePageElseEnglish()
:bg.lang.detect
@set ".bg.lang="
  @if defined .bg.psx (@for /f "delims=" %%L in ('""%.bg.psx%" -NoProfile -NonInteractive -Command [Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName" 2^>NUL') do @set ".bg.lang=%%L")
  @if /i "%.bg.lang%" == "iv" (@set ".bg.lang=")
  @if defined .bg.lang (@goto :eof)
@set ".bg.cp=%.bg.cp0%"
@for %%M in (866:ru 1251:ru 20866:ru 21866:uk 855:ru 1125:uk 437:en 850:en 1252:en 65001:en 852:pl 1250:pl 737:el 1253:el 857:tr 1254:tr 862:he 1255:he 720:ar 1256:ar 775:lt 1257:lt 1258:vi 874:th 932:ja 936:zh 949:ko 950:zh) do @for /f "tokens=1,2 delims=:" %%A in ("%%M") do @if "%%A" == "%.bg.cp%" @set ".bg.lang=%%B"
@set ".bg.cp="
  :bg.lang.en
  @if NOT defined .bg.lang (@set ".bg.lang=en")
@goto :eof

@rem bg.ids(): S in env:.bg.ids .bg.words .bg.err
@rem   collectAndCheckPackageIds()
:bg.ids
@set ".bg.ids="&@set ".bg.i=1"
  :bg.ids.next
@set /a ".bg.i+=1"
@set ".bg.w="
@for /f "tokens=1* delims==" %%A in ('@set argv[%.bg.i%] 2^>NUL') do @if "%%A" == "argv[%.bg.i%]" @set ".bg.w=%%B"
  @if NOT defined .bg.w (@goto :eof)
  @if /i "%.bg.cmd%" == "search" (@goto bg.ids.next)
@set ".bg.bad="
@for /f "delims=abcdefghijklmnopqrstuvwxyz0123456789-" %%X in ("%.bg.w%") do @set ".bg.bad=1"
  @if defined .bg.bad (@set ".bg.err=not a package id: %.bg.w%"&@goto :eof)
@set ".bg.ids=%.bg.ids% %.bg.w%"
@goto bg.ids.next

@rem bg.needLists(): void in env:.bg.err
@rem   updateWhenNoListYet()
:bg.need.lists
  @if exist "%.bg.lists%\packages.txt" (@goto :eof)
@echo No package lists yet; reading them first.
@goto bg.update

@rem bg.update(): void in env:.bg.err .bg.rc
@rem   readRepositoriesIndexOverridesAndRecords()
:bg.update
@rd /s /q "%.bg.lists%" >NUL 2>NUL&@md "%.bg.lists%" >NUL 2>NUL
@for /f "delims==" %%V in ('@set .bg.p. 2^>NUL') do @set "%%V="
@md "%.bg.tmp%" >NUL 2>NUL&@set ".bg.fl=%.bg.tmp%\fetch.lst"&@type NUL >"%.bg.tmp%\fetch.lst"
@for %%O in (%.bg.owners%) do @call :bg.fl.add "https://api.github.com/users/%%O/repos?per_page=100" "%.bg.lists%\repos.%%O.json"
@call :bg.fl.add "%.bg.index%/README.md" "%.bg.lists%\index\README.md"
@echo Reading repositories of %.bg.owners% and the index...
@call :bg.fetch
@for %%O in (%.bg.owners%) do @if exist "%.bg.lists%\repos.%%O.json" @for /f "tokens=2 delims=:," %%N in ('@call "%SystemRoot%\System32\findstr.exe" /r /b /c:"    .name.: .*-for-pm_batget.," "%.bg.lists%\repos.%%O.json"') do @call :bg.repo.add %%O %%N
  @if NOT exist "%.bg.lists%\index\README.md" (@echo(%~n0: the index could not be read; using repositories only>&2&@goto bg.update.recs)
@type NUL >"%.bg.tmp%\fetch.lst"
@for /f "tokens=2 delims=[]" %%I in ('@call "%SystemRoot%\System32\findstr.exe" /b /c:"| [" "%.bg.lists%\index\README.md"') do @call :bg.ov.add %%I
@call :bg.fetch
@for /d %%D in ("%.bg.lists%\index\*") do @call :bg.ov.repo "%%~nxD"
  :bg.update.recs
@type NUL >"%.bg.tmp%\fetch.lst"&@set ".bg.n=0"
@for /f "tokens=1* delims==" %%A in ('@set .bg.p. 2^>NUL') do @call :bg.rec.add "%%A" "%%B"
  @if "%.bg.n%" == "0" (@set ".bg.err=no packages found; check the network and .ini\batget.ini"&@set ".bg.rc=3"&@goto :eof)
@echo Reading %.bg.n% package records...
@call :bg.fetch
@type NUL >"%.bg.lists%\packages.txt"
@for /f "tokens=1* delims==" %%A in ('@set .bg.p. 2^>NUL') do @call :bg.pkg.keep "%%A" "%%B"
@set ".bg.n=0"&@for /f "usebackq" %%L in ("%.bg.lists%\packages.txt") do @set /a ".bg.n+=1"
@echo %.bg.n% packages.
@for /f "delims==" %%V in ('@set .bg.p. 2^>NUL') do @set "%%V="
@goto :eof
  :bg.repo.add
@set ".bg.t=%~2"
@set ".bg.t=%.bg.t:-for-pm_batget=%"
@set ".bg.l=%.bg.t%"
  :bg.repo.lang
@set ".bg.u=%.bg.l:*-in-=%"
  @if NOT "%.bg.u%" == "%.bg.l%" (@set ".bg.l=%.bg.u%"&@goto bg.repo.lang)
  @if NOT "%.bg.l%" == "%.bg.t%" (@call set ".bg.t=%%.bg.t:-in-%.bg.l%=%%")
@set ".bg.l="&@set ".bg.u="
  @if "%.bg.t:~-4%" == "-cli" (@set ".bg.t=%.bg.t:~0,-4%") else if "%.bg.t:~-4%" == "-lib" (@set ".bg.t=%.bg.t:~0,-4%") else if "%.bg.t:~-4%" == "-sys" (@set ".bg.t=%.bg.t:~0,-4%") else if "%.bg.t:~-5%" == "-meta" (@set ".bg.t=%.bg.t:~0,-5%")
@set ".bg.p.%.bg.t%=%~1/%~2"
@goto :eof
  :bg.ov.add
@call :bg.fl.add "%.bg.index%/%~1/README.md" "%.bg.lists%\index\%~1\README.md"
  @if defined .bg.loc (@call :bg.fl.add "%.bg.index%/%~1/%.bg.loc%" "%.bg.lists%\index\%~1\%.bg.loc%")
@goto :eof
  :bg.ov.repo
  @if NOT exist "%.bg.lists%\index\%~1\README.md" (@goto :eof)
@call :bg.rec.read "%.bg.lists%\index\%~1\README.md" .bg.o.
  @if defined .bg.o.repo (@set ".bg.p.%~1=%.bg.o.repo%")
  @if NOT defined .bg.o.repo @if /i "%.bg.o.kind%" == "meta" (@set ".bg.p.%~1=-")
@for /f "delims==" %%V in ('@set .bg.o. 2^>NUL') do @set "%%V="
@goto :eof
  :bg.rec.add
@set ".bg.t=%~1"
@set ".bg.t=%.bg.t:~6%"
@set /a ".bg.n+=1"
  @if "%~2" == "-" (@goto :eof)
@call :bg.fl.add "https://raw.githubusercontent.com/%~2/HEAD/README.md" "%.bg.lists%\pkg\%.bg.t%\README.md"
  @if defined .bg.loc (@call :bg.fl.add "https://raw.githubusercontent.com/%~2/HEAD/%.bg.loc%" "%.bg.lists%\pkg\%.bg.t%\%.bg.loc%")
@goto :eof
  :bg.pkg.keep
@set ".bg.t=%~1"
@set ".bg.t=%.bg.t:~6%"
  @if NOT exist "%.bg.lists%\pkg\%.bg.t%\README.md" @if NOT exist "%.bg.lists%\index\%.bg.t%\README.md" (@echo(%~n0: no README.md for %.bg.t%; skipped>&2&@goto :eof)
@>>"%.bg.lists%\packages.txt" echo(%.bg.t% %~2
@goto :eof

@rem bg.flAdd(url, file): void
@rem   appendDownloadToList(url, outputFile)
:bg.fl.add
@>>"%.bg.fl%" echo(%~1^|%~2
@goto :eof

@rem bg.fetch(): void
@rem   downloadEveryListedFileWithCurlElsePowerShell(listIn.bg.fl)
:bg.fetch
  @if NOT defined .bg.curl (@goto bg.fetch.ps)
@set ".bg.cfg=%.bg.fl%.cfg"
@>"%.bg.cfg%" (
  @echo silent
  @echo show-error
  @echo location
  @echo fail
  @echo create-dirs
  @for /f "usebackq tokens=1* delims=|" %%A in ("%.bg.fl%") do @call :bg.fetch.cfg "%%A" "%%B"
)
@call "%.bg.curl%" -K "%.bg.cfg%" 2>NUL
@del "%.bg.cfg%" >NUL 2>NUL
@goto :eof
  :bg.fetch.cfg
@set ".bg.o=%~2"
@echo url = "%~1"
@echo output = "%.bg.o:\=/%"
@goto :eof
  :bg.fetch.ps
@set "BG_MODE=get"&@set "BG_LIST=%.bg.fl%"
@call "%.bg.psx%" -NoProfile -NonInteractive -EncodedCommand JABQAHIAbwBnAHIAZQBzAHMAUAByAGUAZgBlAHIAZQBuAGMAZQA9ACcAUwBpAGwAZQBuAHQAbAB5AEMAbwBuAHQAaQBuAHUAZQAnAAoAdAByAHkAewBbAE4AZQB0AC4AUwBlAHIAdgBpAGMAZQBQAG8AaQBuAHQATQBhAG4AYQBnAGUAcgBdADoAOgBTAGUAYwB1AHIAaQB0AHkAUAByAG8AdABvAGMAbwBsAD0AWwBOAGUAdAAuAFMAZQByAHYAaQBjAGUAUABvAGkAbgB0AE0AYQBuAGEAZwBlAHIAXQA6ADoAUwBlAGMAdQByAGkAdAB5AFAAcgBvAHQAbwBjAG8AbAAgAC0AYgBvAHIAIAAzADAANwAyAH0AYwBhAHQAYwBoAHsAfQAKAGkAZgAoACQAZQBuAHYAOgBCAEcAXwBNAE8ARABFACAALQBlAHEAIAAnAHQAYQBnACcAKQB7AHQAcgB5AHsAJAByAD0AWwBOAGUAdAAuAEgAdAB0AHAAVwBlAGIAUgBlAHEAdQBlAHMAdABdADoAOgBDAHIAZQBhAHQAZQAoACQAZQBuAHYAOgBCAEcAXwBVAFIATAApADsAJAByAC4AQQBsAGwAbwB3AEEAdQB0AG8AUgBlAGQAaQByAGUAYwB0AD0AJABmAGEAbABzAGUAOwAkAHIALgBNAGUAdABoAG8AZAA9ACcASABFAEEARAAnADsAJAByAC4AVQBzAGUAcgBBAGcAZQBuAHQAPQAnAGIAYQB0AGcAZQB0ACcAOwAkAHMAPQAkAHIALgBHAGUAdABSAGUAcwBwAG8AbgBzAGUAKAApADsAJABzAC4ASABlAGEAZABlAHIAcwBbACcATABvAGMAYQB0AGkAbwBuACcAXQA7ACQAcwAuAEMAbABvAHMAZQAoACkAfQBjAGEAdABjAGgAewB9ADsAZQB4AGkAdAAgADAAfQAKAGYAbwByAGUAYQBjAGgAKAAkAGwAIABpAG4AIABHAGUAdAAtAEMAbwBuAHQAZQBuAHQAIAAtAEwAaQB0AGUAcgBhAGwAUABhAHQAaAAgACQAZQBuAHYAOgBCAEcAXwBMAEkAUwBUACkAewAkAHUALAAkAG8APQAkAGwAIAAtAHMAcABsAGkAdAAgACcAXAB8ACcALAAyAAoAdAByAHkAewAkAGQAPQBTAHAAbABpAHQALQBQAGEAdABoACAALQBQAGEAcgBlAG4AdAAgACQAbwA7AGkAZgAoACQAZAAgAC0AYQBuAGQAIAAtAG4AbwB0ACgAVABlAHMAdAAtAFAAYQB0AGgAIAAtAEwAaQB0AGUAcgBhAGwAUABhAHQAaAAgACQAZAApACkAewBOAGUAdwAtAEkAdABlAG0AIAAtAEkAdABlAG0AVAB5AHAAZQAgAEQAaQByAGUAYwB0AG8AcgB5ACAALQBGAG8AcgBjAGUAIAAtAFAAYQB0AGgAIAAkAGQAfABPAHUAdAAtAE4AdQBsAGwAfQAKAEkAbgB2AG8AawBlAC0AVwBlAGIAUgBlAHEAdQBlAHMAdAAgAC0AVQBzAGUAQgBhAHMAaQBjAFAAYQByAHMAaQBuAGcAIAAtAFUAcwBlAHIAQQBnAGUAbgB0ACAAJwBiAGEAdABnAGUAdAAnACAALQBVAHIAaQAgACQAdQAgAC0ATwB1AHQARgBpAGwAZQAgACQAbwB9AGMAYQB0AGMAaAB7AH0AfQAKAA== >NUL 2>NUL
@set "BG_MODE="&@set "BG_LIST="
@goto :eof

@rem bg.tagOf(id): S in env:.bg.tag
@rem   latestReleaseTagWithoutApi(repositoryIn.bg.repo)
:bg.tag.of
@set ".bg.tag="&@set ".bg.u="
  @if "%.bg.repo%" == "-" (@goto :eof)
@set ".bg.url=https://github.com/%.bg.repo%/releases/latest"
  @if defined .bg.curl (@for /f "delims=" %%U in ('@call "%.bg.curl%" -s -o NUL -w "%%{redirect_url}" "%.bg.url%" 2^>NUL') do @set ".bg.u=%%U")
  @if NOT defined .bg.curl (@set "BG_MODE=tag"&@set "BG_URL=%.bg.url%")
  @if NOT defined .bg.curl (@for /f "delims=" %%U in ('""%.bg.psx%" -NoProfile -NonInteractive -EncodedCommand JABQAHIAbwBnAHIAZQBzAHMAUAByAGUAZgBlAHIAZQBuAGMAZQA9ACcAUwBpAGwAZQBuAHQAbAB5AEMAbwBuAHQAaQBuAHUAZQAnAAoAdAByAHkAewBbAE4AZQB0AC4AUwBlAHIAdgBpAGMAZQBQAG8AaQBuAHQATQBhAG4AYQBnAGUAcgBdADoAOgBTAGUAYwB1AHIAaQB0AHkAUAByAG8AdABvAGMAbwBsAD0AWwBOAGUAdAAuAFMAZQByAHYAaQBjAGUAUABvAGkAbgB0AE0AYQBuAGEAZwBlAHIAXQA6ADoAUwBlAGMAdQByAGkAdAB5AFAAcgBvAHQAbwBjAG8AbAAgAC0AYgBvAHIAIAAzADAANwAyAH0AYwBhAHQAYwBoAHsAfQAKAGkAZgAoACQAZQBuAHYAOgBCAEcAXwBNAE8ARABFACAALQBlAHEAIAAnAHQAYQBnACcAKQB7AHQAcgB5AHsAJAByAD0AWwBOAGUAdAAuAEgAdAB0AHAAVwBlAGIAUgBlAHEAdQBlAHMAdABdADoAOgBDAHIAZQBhAHQAZQAoACQAZQBuAHYAOgBCAEcAXwBVAFIATAApADsAJAByAC4AQQBsAGwAbwB3AEEAdQB0AG8AUgBlAGQAaQByAGUAYwB0AD0AJABmAGEAbABzAGUAOwAkAHIALgBNAGUAdABoAG8AZAA9ACcASABFAEEARAAnADsAJAByAC4AVQBzAGUAcgBBAGcAZQBuAHQAPQAnAGIAYQB0AGcAZQB0ACcAOwAkAHMAPQAkAHIALgBHAGUAdABSAGUAcwBwAG8AbgBzAGUAKAApADsAJABzAC4ASABlAGEAZABlAHIAcwBbACcATABvAGMAYQB0AGkAbwBuACcAXQA7ACQAcwAuAEMAbABvAHMAZQAoACkAfQBjAGEAdABjAGgAewB9ADsAZQB4AGkAdAAgADAAfQAKAGYAbwByAGUAYQBjAGgAKAAkAGwAIABpAG4AIABHAGUAdAAtAEMAbwBuAHQAZQBuAHQAIAAtAEwAaQB0AGUAcgBhAGwAUABhAHQAaAAgACQAZQBuAHYAOgBCAEcAXwBMAEkAUwBUACkAewAkAHUALAAkAG8APQAkAGwAIAAtAHMAcABsAGkAdAAgACcAXAB8ACcALAAyAAoAdAByAHkAewAkAGQAPQBTAHAAbABpAHQALQBQAGEAdABoACAALQBQAGEAcgBlAG4AdAAgACQAbwA7AGkAZgAoACQAZAAgAC0AYQBuAGQAIAAtAG4AbwB0ACgAVABlAHMAdAAtAFAAYQB0AGgAIAAtAEwAaQB0AGUAcgBhAGwAUABhAHQAaAAgACQAZAApACkAewBOAGUAdwAtAEkAdABlAG0AIAAtAEkAdABlAG0AVAB5AHAAZQAgAEQAaQByAGUAYwB0AG8AcgB5ACAALQBGAG8AcgBjAGUAIAAtAFAAYQB0AGgAIAAkAGQAfABPAHUAdAAtAE4AdQBsAGwAfQAKAEkAbgB2AG8AawBlAC0AVwBlAGIAUgBlAHEAdQBlAHMAdAAgAC0AVQBzAGUAQgBhAHMAaQBjAFAAYQByAHMAaQBuAGcAIAAtAFUAcwBlAHIAQQBnAGUAbgB0ACAAJwBiAGEAdABnAGUAdAAnACAALQBVAHIAaQAgACQAdQAgAC0ATwB1AHQARgBpAGwAZQAgACQAbwB9AGMAYQB0AGMAaAB7AH0AfQAKAA==" 2^>NUL') do @set ".bg.u=%%U")
@set "BG_MODE="&@set "BG_URL="
  @if NOT defined .bg.u (@goto :eof)
@set ".bg.t=%.bg.u:*/releases/tag/=%"
  @if NOT "%.bg.t%" == "%.bg.u%" (@set ".bg.tag=%.bg.t%")
@set ".bg.u="&@set ".bg.t="
@goto :eof

@rem bg.recRead(file, prefix): void in env:<prefix><field>
@rem   readFieldTableOfReadme(readmeFile, variablePrefix)
:bg.rec.read
@set ".bg.rf=%~1"&@set ".bg.rp=%~2"&@set ".bg.rl="&@set ".bg.rs="
  @if NOT exist "%.bg.rf%" (@goto bg.rec.read.end)
@for /f "tokens=1,2,3 delims=:|" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /n /b /c:"|" "%.bg.rf%"') do @call :bg.rec.row "%%A" "%%B" "%%C"
  :bg.rec.read.end
@for %%V in (.bg.rf .bg.rp .bg.rl .bg.rs .bg.k .bg.v) do @set "%%V="
@goto :eof
  :bg.rec.row
  @if "%.bg.rs%" == "done" (@goto :eof)
  @if defined .bg.rl (@set /a ".bg.t=%.bg.rl%+1") else (@set ".bg.t=%~1")
  @if NOT "%.bg.t%" == "%~1" (@set ".bg.rs=done"&@goto :eof)
@set ".bg.rl=%~1"
@for /f "tokens=*" %%K in ("%~2") do @set ".bg.k=%%K"
@for /f "tokens=*" %%K in ("%~3") do @set ".bg.v=%%K"
  :bg.rec.row.trim
  @if "%.bg.k:~-1%" == " " (@set ".bg.k=%.bg.k:~0,-1%"&@goto bg.rec.row.trim)
  :bg.rec.row.trimv
  @if defined .bg.v @if "%.bg.v:~-1%" == " " (@set ".bg.v=%.bg.v:~0,-1%"&@goto bg.rec.row.trimv)
  @if NOT defined .bg.rs (@set ".bg.rs=head"&@if /i NOT "%.bg.k%" == "field" (@set ".bg.rs=done")&@goto :eof)
  @if "%.bg.k:~0,3%" == "---" (@goto :eof)
  @if NOT defined .bg.v (@goto :eof)
@set ".bg.v=%.bg.v:`=%"
@set ".bg.v=%.bg.v:[]=%"
@set ".bg.v=%.bg.v:[=%"
@set ".bg.v=%.bg.v:]=%"
@set "%.bg.rp%%.bg.k: =_%=%.bg.v%"
@goto :eof

@rem bg.recLoad(id): void in env:.bg.r.<field> .bg.repo .bg.ov
@rem   mergeRepositoryRecordWithIndexOverride(packageId)
:bg.rec.load
@for /f "delims==" %%V in ('@set .bg.r. 2^>NUL') do @set "%%V="
@set ".bg.repo="&@set ".bg.ov="
@for /f "usebackq tokens=1,2" %%A in ("%.bg.lists%\packages.txt") do @if "%%A" == "%~1" @set ".bg.repo=%%B"
@call :bg.rec.read "%.bg.lists%\pkg\%~1\README.md" .bg.r.
  @if exist "%.bg.lists%\index\%~1\README.md" (@set ".bg.ov=1"&@call :bg.rec.read "%.bg.lists%\index\%~1\README.md" .bg.r.)
  @if NOT defined .bg.r.version (@set ".bg.r.version=-")
  @if NOT defined .bg.r.kind (@set ".bg.r.kind=cli")
@goto :eof

@rem bg.docOf(id): S in env:.bg.doc
@rem   readmeInLanguageElseEnglish(packageId)
:bg.doc.of
@set ".bg.doc=%.bg.lists%\pkg\%~1\README.md"
  @if defined .bg.loc @if exist "%.bg.lists%\pkg\%~1\%.bg.loc%" (@set ".bg.doc=%.bg.lists%\pkg\%~1\%.bg.loc%")
  @if NOT exist "%.bg.doc%" (@set ".bg.doc=%.bg.lists%\index\%~1\README.md")
  @if defined .bg.loc @if exist "%.bg.lists%\index\%~1\%.bg.loc%" @if NOT exist "%.bg.lists%\pkg\%~1\%.bg.loc%" (@set ".bg.doc=%.bg.lists%\index\%~1\%.bg.loc%")
@goto :eof

@rem bg.line(id): void
@rem   printIdVersionMarkAndSummary(packageId)
:bg.line
@call :bg.rec.load %1
@call :bg.doc.of %1
@set ".bg.mk=  "
@for /f "tokens=1* delims==" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /b /c:"pkg.%~1.ref=" "%.bg.status%"') do @set ".bg.mk=i "
@set ".bg.pad=%~1                    "&@set ".bg.vp=%.bg.r.version%          "
@set ".bg.pre=%.bg.mk%%.bg.pad:~0,17%%.bg.vp:~0,8%"
@set ".bg.sl="
@for /f "usebackq skip=1 delims=" %%S in ("%.bg.doc%") do @if NOT defined .bg.sl @set ".bg.sl=1"&@echo(%.bg.pre%%%S
@goto :eof

@rem bg.search(): void
@rem   printPackagesMatchingEveryWord(wordsInArgv)
:bg.search
@set ".bg.hits=0"
@for /f "usebackq tokens=1" %%I in ("%.bg.lists%\packages.txt") do @call :bg.search.one %%I
  @if "%.bg.hits%" == "0" (@echo Nothing found.&@set ".bg.rc=1")
@goto :eof
  :bg.search.one
@set ".bg.i=1"&@set ".bg.sid=%~1"
  :bg.search.word
@set /a ".bg.i+=1"
@set ".bg.w="
@for /f "tokens=1* delims==" %%A in ('@set argv[%.bg.i%] 2^>NUL') do @if "%%A" == "argv[%.bg.i%]" @set ".bg.w=%%B"
  @if NOT defined .bg.w (@set /a ".bg.hits+=1"&@call :bg.line %.bg.sid%&@goto :eof)
@set ".bg.ok="
@md "%.bg.tmp%" >NUL 2>NUL
@>"%.bg.tmp%\word.txt" echo(%.bg.w%
@echo(%.bg.sid%| "%SystemRoot%\System32\findstr.exe" /i /l /g:"%.bg.tmp%\word.txt" >NUL 2>NUL&&@set ".bg.ok=1"
@for %%F in ("%.bg.lists%\pkg\%.bg.sid%\README*.md" "%.bg.lists%\index\%.bg.sid%\README*.md") do @if NOT defined .bg.ok @"%SystemRoot%\System32\findstr.exe" /i /l /g:"%.bg.tmp%\word.txt" "%%~F" >NUL 2>NUL&&@set ".bg.ok=1"
  @if NOT defined .bg.ok (@goto :eof)
@goto bg.search.word

@rem bg.list(): void
@rem   printAllOrInstalledPackages()
:bg.list
@for /f "usebackq tokens=1" %%I in ("%.bg.lists%\packages.txt") do @call :bg.list.one %%I
@goto :eof
  :bg.list.one
  @if NOT defined .bg.inst (@goto bg.line)
@for /f "tokens=1* delims==" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /b /c:"pkg.%~1.ref=" "%.bg.status%"') do @call :bg.line %1
@goto :eof

@rem bg.show(id): void
@rem   printMergedRecordSourceAndDescription(packageId)
:bg.show
@call :bg.rec.load %1
  @if NOT defined .bg.repo (@echo(%~n0: no package %1>&2&@set ".bg.rc=1"&@goto :eof)
@call :bg.doc.of %1
@call :bg.tag.of
@set ".bg.from=main, no release yet: files are not checked"
  @if defined .bg.tag (@set ".bg.from=release %.bg.tag%, files checked with SHA256SUMS")
@set ".bg.now=not installed"
@for /f "tokens=1* delims==" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /b /c:"pkg.%~1.ref=" "%.bg.status%"') do @set ".bg.now=installed: %%B"
@echo(%~1 %.bg.r.version% (%.bg.r.kind%, %.bg.now%)
  @if "%.bg.repo%" == "-" (@echo(from:     the index: a meta package, only what it depends on) else (@echo(from:     https://github.com/%.bg.repo% ^(%.bg.from%^))
  @if defined .bg.ov (@echo(override: %.bg.index%/%~1/README.md)
@for %%F in (category bin lib vendor files asset depends license) do @call :bg.show.field %%F
@echo(
@for /f "tokens=1* delims=:" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /n /r /c:".*" "%.bg.doc%" ^| "%SystemRoot%\System32\findstr.exe" /v /b /r /c:"1:" /c:"[0-9]*:|" /c:"[0-9]*:```" ^| "%SystemRoot%\System32\findstr.exe" /v /c:"]: http"') do @echo(%%B
@echo(
@goto :eof
  :bg.show.field
@call set ".bg.t=%%.bg.r.%~1%%"
  @if NOT defined .bg.t (@goto :eof)
@set ".bg.pad=%~1:         "
@echo(%.bg.pad:~0,10%%.bg.t%
@goto :eof

@rem bg.install(): void in env:.bg.err .bg.rc
@rem   planWithDependenciesAskThenPlaceEveryPackage(idsIn.bg.ids)
:bg.install
@for %%P in (.bg.seen. .bg.path. .bg.want. .bg.dep. .bg.repo. .bg.ver. .bg.tag.) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
@set ".bg.plan="
@for %%I in (%.bg.ids%) do @set ".bg.want.%%I=1"
@for %%I in (%.bg.ids%) do @if NOT defined .bg.err @call :bg.walk %%I
  @if defined .bg.err (@goto :eof)
  @if NOT defined .bg.plan (@echo Nothing to do: everything asked for is installed.&@goto :eof)
@echo Packages to install:
@for %%I in (%.bg.plan%) do @call :bg.plan.show %%I
@call :bg.ask "Install them?"
  @if NOT defined .bg.yes.now (@echo Nothing was installed.&@set ".bg.rc=1"&@goto :eof)
@for %%I in (%.bg.plan%) do @if NOT defined .bg.err @call :bg.put %%I
@goto :eof

@rem bg.walk(id): void in env:.bg.plan .bg.err
@rem   addDependenciesFirstThenPackage(packageId)
:bg.walk
  @if defined .bg.seen.%~1 (@goto :eof)
  @if defined .bg.path.%~1 (@set ".bg.err=dependency cycle at %~1"&@set ".bg.rc=4"&@goto :eof)
@call :bg.rec.load %1
  @if NOT defined .bg.repo (@set ".bg.err=no package %~1; try %~n0 update"&@set ".bg.rc=1"&@goto :eof)
@set ".bg.path.%~1=1"&@set ".bg.dep.%~1=%.bg.r.depends%"&@set ".bg.repo.%~1=%.bg.repo%"&@set ".bg.ver.%~1=%.bg.r.version%"
@call set ".bg.t=%%.bg.dep.%~1%%"
@for %%D in (%.bg.t%) do @if NOT defined .bg.err @call :bg.walk %%D
@set ".bg.path.%~1="&@set ".bg.seen.%~1=1"
  @if defined .bg.err (@goto :eof)
@set ".bg.have="
@for /f "tokens=1* delims==" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /b /c:"pkg.%~1.ref=" "%.bg.status%"') do @set ".bg.have=%%B"
  @if defined .bg.have @if NOT defined .bg.want.%~1 (@goto :eof)
@set ".bg.plan=%.bg.plan% %~1"
@goto :eof

@rem bg.planShow(id): void in env:.bg.tag.<id>
@rem   printPackageVersionAndSource(packageId)
:bg.plan.show
@call set ".bg.repo=%%.bg.repo.%~1%%"
@call :bg.tag.of
@set ".bg.tag.%~1=%.bg.tag%"
@call set ".bg.t=%%.bg.ver.%~1%%"
@set ".bg.pad=%~1                    "&@set ".bg.vp=%.bg.t%          "
@set ".bg.from=main, no release yet: files are not checked"
  @if defined .bg.tag (@set ".bg.from=release %.bg.tag%")
@set ".bg.how="
  @if NOT defined .bg.want.%~1 (@set ".bg.how=, needed by others")
@for /f "tokens=1* delims==" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /b /c:"pkg.%~1.ref=" "%.bg.status%"') do @set ".bg.how=, again over %%B"
  @if "%.bg.repo%" == "-" (@echo(  %.bg.pad:~0,17%%.bg.vp:~0,8%meta package of the index: only what it depends on%.bg.how%&@goto :eof)
@echo(  %.bg.pad:~0,17%%.bg.vp:~0,8%from https://github.com/%.bg.repo% (%.bg.from%%.bg.how%)
@goto :eof

@rem bg.ask(question): B in env:.bg.yes.now
@rem   askYesOrNo(question)
:bg.ask
@set ".bg.yes.now="&@set ".bg.ans="
  @if defined .bg.yes (@echo(%~1 [y/N] y&@set ".bg.yes.now=1"&@goto :eof)
@set /p ".bg.ans=%~1 [y/N] "
  @if /i "%.bg.ans%" == "y" (@set ".bg.yes.now=1")
  @if /i "%.bg.ans%" == "yes" (@set ".bg.yes.now=1")
@set ".bg.ans="
@goto :eof

@rem bg.put(id): void in env:.bg.err .bg.rc .bg.self
@rem   downloadCheckPlaceAndRecordPackage(packageId)
:bg.put
@call :bg.rec.load %1
@set ".bg.id=%~1"
@call set ".bg.tag=%%.bg.tag.%~1%%"
@set ".bg.ref=%.bg.tag%"
  @if NOT defined .bg.ref (@set ".bg.ref=HEAD")
@set ".bg.st=%.bg.tmp%\%~1"&@rd /s /q "%.bg.tmp%\%~1" >NUL 2>NUL
@md "%.bg.tmp%\%~1" >NUL 2>NUL
@set ".bg.fl=%.bg.tmp%\%~1.lst"&@set ".bg.map=%.bg.tmp%\%~1.map"
@type NUL >"%.bg.tmp%\%~1.lst"&@type NUL >"%.bg.tmp%\%~1.map"
  @if defined .bg.r.asset @if NOT defined .bg.tag (@set ".bg.err=%~1 is shipped as release files and has no release yet"&@set ".bg.rc=3"&@goto :eof)
  @if /i "%.bg.r.kind%" == "cli" @if /i NOT "%.bg.r.shim%" == "no" (@for %%B in (%.bg.r.bin%) do @call :bg.map.bin %%B ".babin\%%B.bat")
  @if /i "%.bg.r.kind%" == "cli" @if /i "%.bg.r.shim%" == "no" (@for %%B in (%.bg.r.bin%) do @call :bg.map.bin %%B "")
  @if /i "%.bg.r.kind%" == "lib" (@for %%L in (%.bg.r.lib%) do @call :bg.map.add "lib/%%L.cmd" ".balib\%~1\%%L.cmd" ".balib\%%L.bat")
  @if /i "%.bg.r.kind%" == "system" (@for %%B in (%.bg.r.bin%) do @call :bg.map.add "%%B.bat" ".babin\%%B.bat" "")
@for %%F in (%.bg.r.files%) do @call :bg.map.add "%%F" "%%F" ""
  @if defined .bg.tag (@call :bg.fl.add "https://github.com/%.bg.repo%/releases/download/%.bg.tag%/SHA256SUMS" "%.bg.st%\SHA256SUMS")
@echo Downloading %~1...
@call :bg.fetch
  @if defined .bg.tag @if NOT exist "%.bg.st%\SHA256SUMS" (@set ".bg.err=%~1: SHA256SUMS of release %.bg.tag% could not be read"&@set ".bg.rc=3"&@goto :eof)
@set ".bg.cf=0"
@for /f "usebackq tokens=1,2,3 delims=|" %%A in ("%.bg.map%") do @if NOT defined .bg.err @call :bg.check "%%A" "%%B" "%%C"
  @if defined .bg.err (@goto :eof)
  @if "%.bg.cf%" == "0" (@goto bg.put.place)
@call :bg.ask "Replace these files, which %~n0 did not install?"
  @if NOT defined .bg.yes.now (@set ".bg.err=%~1 was not installed"&@set ".bg.rc=4"&@goto :eof)
  :bg.put.place
@"%SystemRoot%\System32\findstr.exe" /v /b /c:"pkg.%~1." "%.bg.status%" | "%SystemRoot%\System32\findstr.exe" /v /e /c:"=%~1" >"%.bg.status%.new"
@move /y "%.bg.status%.new" "%.bg.status%" >NUL
@type NUL >"%.bg.var%\info\%~1.files"
@for /f "usebackq tokens=1,2,3 delims=|" %%A in ("%.bg.map%") do @call :bg.place "%%A" "%%B" "%%C"
@set ".bg.ver=%.bg.r.version%"&@set ".bg.how=%.bg.tag%"
  @if NOT defined .bg.how (@set ".bg.how=main")
@>>"%.bg.status%" echo(pkg.%~1.ref=%.bg.how%
@>>"%.bg.status%" echo(pkg.%~1.repo=%.bg.repo%
@>>"%.bg.status%" echo(pkg.%~1.version=%.bg.ver%
  @if NOT defined .bg.want.%~1 (@>>"%.bg.status%" echo(pkg.%~1.auto=1)
@echo Installed %~1 %.bg.ver% from https://github.com/%.bg.repo% @ %.bg.how%
@rd /s /q "%.bg.st%" >NUL 2>NUL&@del "%.bg.fl%" "%.bg.map%" >NUL 2>NUL
@goto :eof
  :bg.map.bin
@set ".bg.a="
@for %%A in (%.bg.r.asset%) do @if /i "%%A" == "%~1.bat" @set ".bg.a=1"
  @if defined .bg.a (@call :bg.map.add "%~1.bat" ".babin\%.bg.id%\%~1.bat" "%~2" asset) else (@call :bg.map.add "bin/%~1.cmd" ".babin\%.bg.id%\%~1.cmd" "%~2")
@set ".bg.a="
@goto :eof
  :bg.map.add
@>>"%.bg.map%" echo(%~1^|%~2^|%~3
@set ".bg.t=%~1"
  @if "%~4" == "asset" (@call :bg.fl.add "https://github.com/%.bg.repo%/releases/download/%.bg.tag%/%~1" "%.bg.st%\%.bg.t:/=\%"&@goto :eof)
@call :bg.fl.add "https://raw.githubusercontent.com/%.bg.repo%/%.bg.ref%/%~1" "%.bg.st%\%.bg.t:/=\%"
@goto :eof

@rem bg.check(src, dst, shim): void in env:.bg.err .bg.cf
@rem   checkDownloadHashAndOwnership(sourcePath, destinationPath, shimPath)
:bg.check
@set ".bg.t=%~1"&@set ".bg.sf=%.bg.st%\%~1"
@set ".bg.sf=%.bg.sf:/=\%"
  @if NOT exist "%.bg.sf%" (@set ".bg.err=%.bg.id%: %~1 could not be downloaded"&@set ".bg.rc=3"&@goto :eof)
  @if NOT defined .bg.tag (@goto bg.check.own)
@set ".bg.h="&@set ".bg.want="
@for /f "skip=1 delims=" %%H in ('@call "%SystemRoot%\System32\certutil.exe" -hashfile "%.bg.sf%" SHA256') do @if NOT defined .bg.h @set ".bg.h=%%H"
@set ".bg.h=%.bg.h: =%"
@for /f "usebackq tokens=1,2" %%A in ("%.bg.st%\SHA256SUMS") do @if "%%B" == "%~1" (@set ".bg.want=%%A") else if "%%B" == "*%~1" (@set ".bg.want=%%A")
  @if NOT defined .bg.want (@set ".bg.err=%.bg.id%: %~1 is not in SHA256SUMS"&@set ".bg.rc=3"&@goto :eof)
  @if /i NOT "%.bg.h%" == "%.bg.want%" (@set ".bg.err=%.bg.id%: %~1 does not match SHA256SUMS"&@set ".bg.rc=3"&@goto :eof)
  :bg.check.own
@call :bg.own "%~2"
  @if NOT "%~3" == "" (@call :bg.own "%~3")
@goto :eof
  :bg.own
  @if NOT exist "%.bg.root%\%~1" (@goto :eof)
@set ".bg.o="
@for /f "tokens=1* delims==" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /b /i /c:"own.%~1=" "%.bg.status%"') do @set ".bg.o=%%B"
  @if "%.bg.o%" == "%.bg.id%" (@goto :eof)
@set /a ".bg.cf+=1"
  @if defined .bg.o (@echo(  %~1 belongs to %.bg.o%) else (@echo(  %~1 exists and was not installed by %~n0)
@goto :eof

@rem bg.place(src, dst, shim): void in env:.bg.self
@rem   moveDownloadedFileIntoPlaceAndWriteShim(sourcePath, destinationPath, shimPath)
:bg.place
@set ".bg.sf=%.bg.st%\%~1"&@set ".bg.df=%.bg.root%\%~2"
@set ".bg.sf=%.bg.sf:/=\%"&@set ".bg.df=%.bg.df:/=\%"&@set ".bg.dr=%~2"
@set ".bg.dr=%.bg.dr:/=\%"
@for %%D in ("%.bg.df%") do @md "%%~dpD" >NUL 2>NUL
  @if /i "%.bg.df%" == "%.bg.me%" (@copy /y "%.bg.sf%" "%.bg.me%.new" >NUL&@set ".bg.self=%.bg.me%.new"&@goto bg.place.rec)
@copy /y "%.bg.sf%" "%.bg.df%" >NUL
  :bg.place.rec
@>>"%.bg.status%" echo(own.%.bg.dr%=%.bg.id%
@>>"%.bg.var%\info\%.bg.id%.files" echo(%.bg.dr%
  @if "%~3" == "" (@goto :eof)
@set ".bg.sh=%~3"&@set ".bg.dr=%~2"
@for %%N in ("%~2") do @set ".bg.dr=%%~nxN"
@>"%.bg.root%\%~3" echo @"%%~dp0%.bg.id%\%.bg.dr%" %%*
@>>"%.bg.status%" echo(own.%~3=%.bg.id%
@>>"%.bg.var%\info\%.bg.id%.files" echo(%~3
@goto :eof

@rem bg.remove(): void in env:.bg.err .bg.rc
@rem   askThenRemoveFilesOfInstalledPackages(idsIn.bg.ids)
:bg.remove
@for %%I in (%.bg.ids%) do @if NOT defined .bg.err @call :bg.rm.check %%I
  @if defined .bg.err (@goto :eof)
@echo Packages to remove:%.bg.ids%
@call :bg.ask "Remove them?"
  @if NOT defined .bg.yes.now (@echo Nothing was removed.&@set ".bg.rc=1"&@goto :eof)
@for %%I in (%.bg.ids%) do @call :bg.rm.one %%I
@goto :eof
  :bg.rm.check
@set ".bg.have="
@for /f "tokens=1* delims==" %%A in ('@call "%SystemRoot%\System32\findstr.exe" /b /c:"pkg.%~1.ref=" "%.bg.status%"') do @set ".bg.have=%%B"
  @if NOT defined .bg.have (@set ".bg.err=%~1 is not installed"&@set ".bg.rc=1"&@goto :eof)
@for /f "usebackq" %%F in ("%.bg.var%\info\%~1.files") do @if /i "%.bg.root%\%%F" == "%.bg.me%" @set ".bg.err=%~n0 cannot remove %~1, which it runs from"&@set ".bg.rc=4"
  @if defined .bg.err (@goto :eof)
@for /f "tokens=2 delims=." %%P in ('@call "%SystemRoot%\System32\findstr.exe" /r /b /c:"pkg\..*\.ref=" "%.bg.status%"') do @call :bg.rm.rdep %%P %1
@goto :eof
  :bg.rm.rdep
@set ".bg.t= %.bg.ids% "
@call set ".bg.u=%%.bg.t: %~1 =%%"
  @if NOT "%.bg.u%" == "%.bg.t%" (@goto :eof)
  @if NOT exist "%.bg.lists%\packages.txt" (@goto :eof)
@call :bg.rec.load %1
@for %%D in (%.bg.r.depends%) do @if "%%D" == "%~2" @set ".bg.err=%~1 depends on %~2; remove %~1 too, or keep %~2"&@set ".bg.rc=4"
@goto :eof
  :bg.rm.one
@for /f "usebackq delims=" %%F in ("%.bg.var%\info\%~1.files") do @del /f /q "%.bg.root%\%%F" >NUL 2>NUL
@for /f "usebackq delims=" %%F in ("%.bg.var%\info\%~1.files") do @for %%D in ("%.bg.root%\%%F") do @rd "%%~dpD" >NUL 2>NUL
@del "%.bg.var%\info\%~1.files" >NUL 2>NUL
@"%SystemRoot%\System32\findstr.exe" /v /b /c:"pkg.%~1." "%.bg.status%" | "%SystemRoot%\System32\findstr.exe" /v /e /c:"=%~1" >"%.bg.status%.new"
@move /y "%.bg.status%.new" "%.bg.status%" >NUL
@echo Removed %~1.
@goto :eof

@rem bg.clean(): void
@rem   removeCommandVariables()
:bg.clean
@for %%P in (.bg. argv[ argk[) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
@set "argc="
@goto :eof

@rem argp(file, args...): N in env:ERRORLEVEL
@rem   explainArgumentParse(batchFile, arguments)
:argp
@set ".argp.cli=1"&@set ".argp.src=%~f1"&@set ".argp.name=%~n0"
  @if "%~1" == "" (@echo usage: %~n0 file [args...]&@set "ERRORLEVEL=2"&@goto .std.err.out)
  @if NOT exist "%~f1" (@echo [%~n0] file not found: %~1&@set "ERRORLEVEL=2"&@goto .std.err.out)
@shift /1
@goto .argp.parse.init

@rem argp.begin(): void in env:argc .argp.tmp .argp.decl .argp.err
@rem   resetStateMakeTemporaryFileAndReadDeclarations(fileIn.argp.src)
:.argp.begin
@set ".argp.i=0"
@for /f "delims==" %%V in ('@set argv[ 2^>NUL') do @set "%%V="
@for /f "delims==" %%V in ('@set argk[ 2^>NUL') do @set "%%V="
@for /f "delims==" %%V in ('@set .argp.r 2^>NUL') do @set "%%V="
@set "argc=0"&@set ".argp.rn=0"&@set ".argp.ri=0"
@set ".argp.dash="&@set ".argp.err="&@set ".argp.bnd="&@set ".argp.halt="
  @if NOT defined .argp.ns (@set ".argp.ns=arg")
@set ".argp.ci="
  @if defined .argp.win (@set ".argp.ci=/i")
@call :.argp.tmp.new
@call :.argp.echo.probe
@set ".argp.decl="
@for /f "delims=" %%L in ('@type "%.argp.src%" ^| "%WinDir%\System32\find.exe" ":%.argp.ns%[" ^| "%WinDir%\System32\find.exe" /v "@"') do @set ".argp.l=%%L"&@call :.argp.decl.add
@goto :eof

@rem argp.step(): void in env:.argp.hit .argp.done .argp.err argc argv[] argk[]
@rem   advanceToNextHandlerStoringPositionals()
:.argp.step
@set ".argp.hit="&@set ".argp.done="
  @if defined .argp.bnd (@goto .argp.bundle)
  :.argp.loop
@call :.argp.pop.raw
  @if defined .argp.end (@set ".argp.done=1"&@goto :eof)
@set /a ".argp.i+=1"
  @if defined .argp.dash (@goto .argp.positional)
  @if NOT "%.argp.k%" == "p" (@goto .argp.positional)
  @if "%.argp.w%" == "--" (@set ".argp.dash=1"&@set ".argp.hit=(end of options)"&@if defined .argp.cli (@goto .argp.cli.row) else @goto .argp.loop)
@set ".argp.o=%.argp.w%"&@set ".argp.ow=%.argp.w%"&@set ".argp.bnd="&@set ".argp.wv="
  :.argp.match
@set ".argp.c=%.argp.o:?={w}%"&@set ".argp.hit="
  @if defined .argp.win (@if "%.argp.c:~0,1%" == "-" (@set ".argp.c=/%.argp.c:~1%"))
@for %%P in (%.argp.decl%) do @for /f "tokens=1* delims=#" %%A in ("%%~P") do @if %.argp.ci% "%%A" == "%.argp.c%" @if NOT defined .argp.hit @set ".argp.hit=%%B"
  @if defined .argp.hit (@set ".argp.hit=%.argp.hit:{w}=?%")
  @if defined .argp.hit (@if defined .argp.cli (@goto .argp.cli.row) else @goto :eof)
  @if defined .argp.win (@goto .argp.wopt)
  @if NOT "%.argp.o:~0,1%" == "-" (@goto .argp.positional)
  @if "%.argp.o%" == "-" (@goto .argp.positional)
  @if "%.argp.o:~0,2%" == "--" (@set ".argp.err=unrecognized option '%.argp.o%'"&@goto .argp.bad)
  @if NOT "%.argp.o:~2%" == "" (@set ".argp.bnd=%.argp.o:~2%"&@set ".argp.o=%.argp.o:~0,2%"&@goto .argp.match)
@set ".argp.err=invalid option -- '%.argp.o:~1%'"
  :.argp.bad
@set ".argp.hit=(%.argp.err%)"
  @if defined .argp.cli (@goto .argp.cli.row)
@goto :eof
  :.argp.wopt
@set ".argp.t="
@for %%C in (0 1 2 3 4 5 6 7 8 9) do @if "%.argp.o:~0,1%%.argp.o:~1,1%" == "-%%C" @set ".argp.t=1"
  @if defined .argp.t (@goto .argp.positional)
  @if "%.argp.c%" == "/{w}" (@goto .argp.whelp)
  @if "%.argp.c%" == "/" (@goto .argp.positional)
  @if NOT "%.argp.c:~0,1%" == "/" (@goto .argp.positional)
  @if defined .argp.wv (@goto .argp.wbad)
@set ".argp.t=%.argp.o::=%"
  @if "%.argp.t%" == "%.argp.o%" (@goto .argp.wbad)
@for /f "tokens=1* delims=:" %%A in ("%.argp.o%") do @set ".argp.o=%%A"&@set ".argp.bnd=%%B"
@set ".argp.wv=1"&@goto .argp.match
  :.argp.wbad
@set ".argp.bnd="&@set ".argp.err=Invalid argument or option - '%.argp.ow%'."&@goto .argp.bad
  :.argp.whelp
@set ".argp.hit=%.argp.ns%.help"
  @if defined .argp.cli (@goto .argp.cli.row)
@goto :eof
  :.argp.bundle
  @if defined .argp.win (@goto .argp.wbad)
@set ".argp.o=-%.argp.bnd:~0,1%"&@set ".argp.bnd=%.argp.bnd:~1%"
@goto .argp.match
  :.argp.positional
@set /a "argc+=1"
@set argv[%argc%]=%.argp.e%
@set "argk[%argc%]=%.argp.k%"&@set ".argp.hit=argv[%argc%]"
  @if defined .argp.cli (@goto .argp.cli.row)
@goto .argp.again
  :.argp.cli.row
@echo(%.argp.i% %.argp.k% %.argp.e% -^> %.argp.hit%
@set ".argp.err="
  :.argp.again
@set ".argp.hit="
  @if defined .argp.bnd (@goto .argp.bundle)
@goto .argp.loop

@rem argp.pop(): void in env:.argp.k .argp.w .argp.e .argp.v .argp.end
@rem   takeNextWordAsValue()
:.argp.pop
  @if defined .argp.bnd (@set ".argp.w=%.argp.bnd%"&@set ".argp.bnd="&@set ".argp.k=p"&@set ".argp.end="&@goto .argp.cap.esc)
  :.argp.pop.raw
@set /a ".argp.ri+=1"
  @if %.argp.ri% GTR %.argp.rn% (@set ".argp.ri=%.argp.rn%"&@set ".argp.end=1"&@set ".argp.w="&@set ".argp.k="&@set ".argp.e="&@set ".argp.v="&@goto :eof)
@set ".argp.end="&@set ".argp.w="
@call set ".argp.k=%%.argp.rk[%.argp.ri%]%%"
  @if defined .argp.rw[%.argp.ri%] (@call set ".argp.w=%%.argp.rw[%.argp.ri%]%%")
@goto .argp.cap.esc

@rem argp.look(): void in env:.argp.k .argp.w .argp.e .argp.v .argp.end
@rem   readNextWordWithoutTakingIt()
:.argp.look
  @if defined .argp.bnd (@set ".argp.w=%.argp.bnd%"&@set ".argp.k=p"&@set ".argp.end="&@goto .argp.cap.esc)
@set /a ".argp.t=%.argp.ri%+1"
  @if %.argp.t% GTR %.argp.rn% (@set ".argp.end=1"&@set ".argp.w="&@set ".argp.k="&@set ".argp.e="&@set ".argp.v="&@goto :eof)
@set ".argp.end="&@set ".argp.w="
@call set ".argp.k=%%.argp.rk[%.argp.t%]%%"
  @if defined .argp.rw[%.argp.t%] (@call set ".argp.w=%%.argp.rw[%.argp.t%]%%")
@goto .argp.cap.esc

@rem argp.needErr(): void in env:.argp.err
@rem   describeMissingValue(optionIn.argp.o)
:.argp.need.err
  @if defined .argp.win (@set ".argp.err=Invalid syntax. Value expected for '%.argp.o%'."&@goto :eof)
  @if "%.argp.o:~0,2%" == "--" (@set ".argp.err=option '%.argp.o%' requires an argument") else (@set ".argp.err=option requires an argument -- '%.argp.o:~1%'")
@goto :eof

@rem argp.failOut(): void in env:ERRORLEVEL
@rem   printErrorAndFreezeExitCode(errorIn.argp.err)
:.argp.fail.out
  @if defined .argp.onexit @call %%.argp.onexit%% >NUL 2>NUL
  @if defined .argp.win (@goto .argp.wfail)
@for /f "delims=" %%E in ("%.argp.err%") do @echo(%.argp.name%: %%E>&2
@echo(Try '%.argp.name% --help' for more information.>&2
  @if NOT defined .argp.code (@set ".argp.code=2")
@set "ERRORLEVEL=%.argp.code%"&@call :.argp.clean all&@goto :eof
  :.argp.wfail
  @if NOT defined .argp.prog (@set ".argp.prog=%.argp.name%")
@for /f "delims=" %%E in ("%.argp.err%") do @echo(ERROR: %%E>&2
@echo(Type "%.argp.prog% /?" for usage.>&2
  @if NOT defined .argp.code (@set ".argp.code=1")
@set "ERRORLEVEL=%.argp.code%"&@call :.argp.clean all&@goto :eof

@rem argp.capPre(): void
@rem   prepareRemCapture()
:.argp.cap.pre
@set ".argp.pr=%PROMPT%"&@set "PROMPT=#"
@goto :eof

@rem argp.capPost(): void in env:.argp.rn .argp.rw[] .argp.rk[] .argp.end
@rem   analyzeAndStoreCapturedArgument()
:.argp.cap.post
  @if defined .argp.eoff (@echo off)
@set "PROMPT=%.argp.pr%"&@set ".argp.pr="&@set ".argp.r="
@for /f "usebackq delims=" %%L in ("%.argp.tmp%") do @set ".argp.r=%%L"
@set ".argp.r=%.argp.r:"={q}%"
@set ".argp.r=%.argp.r:~7,-3%"
@set ".argp.end="&@set ".argp.w="&@set ".argp.k="
  @if NOT defined .argp.r (@set ".argp.end=1"&@goto :eof)
@set ".argp.t=%.argp.r:{q}=%"
  @if "%.argp.t%" == "%.argp.r%" (@set ".argp.k=p"&@set ".argp.w=%.argp.r%"&@goto .argp.cap.store)
@set ".argp.k=j"
  @if NOT "%.argp.r:~0,3%" == "{q}" (@goto .argp.cap.junk)
  @if NOT "%.argp.r:~-3%" == "{q}" (@goto .argp.cap.junk)
  @if "%.argp.r:~5,1%" == "" (@goto .argp.cap.junk)
@set ".argp.w=%.argp.r:~3,-3%"
  @if NOT defined .argp.w (@set ".argp.k=q"&@goto .argp.cap.store)
@set ".argp.t=%.argp.w:{q}{q}=%"
  @if NOT defined .argp.t (@set ".argp.k=e"&@set ".argp.w=%.argp.w:{q}{q}={q}%"&@goto .argp.cap.store)
  @if NOT "%.argp.t:{q}=%" == "%.argp.t%" (@goto .argp.cap.junk)
  @if "%.argp.t%" == "%.argp.w%" (@set ".argp.k=q") else (@set ".argp.k=e"&@set ".argp.w=%.argp.w:{q}{q}={q}%")
@goto .argp.cap.store
  :.argp.cap.junk
@set ".argp.w=%.argp.r:{q}{q}={e}%"
@set ".argp.w=%.argp.w:{q}=%"
  @if defined .argp.w (@set ".argp.w=%.argp.w:{e}={q}%")
  :.argp.cap.store
@set /a ".argp.rn+=1"
@set ".argp.rk[%.argp.rn%]=%.argp.k%"
@set ".argp.rw[%.argp.rn%]=%.argp.w%"
@goto :eof

@rem argp.capEsc(): void in env:.argp.e .argp.v
@rem   escapeWordForOneExpansion(wordIn.argp.w)
:.argp.cap.esc
@set ".argp.e="&@set ".argp.v="
  @if NOT defined .argp.w (@goto :eof)
@set ".argp.t=%.argp.w:^=^^^^%"
@set ".argp.t=%.argp.t:&=^^^&%"
@set ".argp.t=%.argp.t:|=^^^|%"
@set ".argp.t=%.argp.t:<=^^^<%"
@set ".argp.t=%.argp.t:>=^^^>%"
@set .argp.e=%.argp.t:{q}=^^^"%
@set .argp.v=%.argp.e%
@set ".argp.t="
@goto :eof

@rem argp.declAdd(): void in env:.argp.decl .argp.err
@rem   registerOptionDeclaration(lineIn.argp.l)
:.argp.decl.add
@set ".argp.l=%.argp.l:"={q}%"
@for /f "tokens=1" %%T in ("%.argp.l%") do @set ".argp.n=%%T"
@call set ".argp.t=%%.argp.n:*:%.argp.ns%[=%%"
  @if NOT ":%.argp.ns%[%.argp.t%" == "%.argp.n%" (@goto :eof)
@set ".argp.n=%.argp.n:~1%"
@set ".argp.n=%.argp.n:?={w}%"
  @if NOT "%.argp.n:/{w}=%" == "%.argp.n%" (@set ".argp.err=label :%.argp.n:{w}=?% contains /? which goto cannot reach"&@goto :eof)
@set ".argp.t=%.argp.t:~0,-1%"
@set ".argp.t=%.argp.t:?={w}%"
@for %%A in (%.argp.t:][= %) do @call :.argp.decl.pair %%A
@goto :eof
  :.argp.decl.pair
@set ".argp.decl=%.argp.decl% "%~1#%.argp.n%""
@goto :eof

@rem argp.echoProbe(): void in env:.argp.eoff
@rem   switchEchoOnRememberingState()
:.argp.echo.probe
@set ".argp.eoff="&@set ".argp.e0="&@set ".argp.e1="
@>"%.argp.tmp%" echo
@for /f "usebackq delims=" %%S in ("%.argp.tmp%") do @set ".argp.e0=%%S"
@echo on
@>"%.argp.tmp%" echo
@for /f "usebackq delims=" %%S in ("%.argp.tmp%") do @set ".argp.e1=%%S"
  @if NOT "%.argp.e0%" == "%.argp.e1%" (@echo off&@set ".argp.eoff=1")
@set ".argp.e0="&@set ".argp.e1="
@goto :eof

@rem argp.tmpNew(): S in env:.argp.tmp
@rem   makeTemporaryFileName()
:.argp.tmp.new
@set ".argp.tmp=%date%%time%"
@set ".argp.tmp=%.argp.tmp::=%"
@set ".argp.tmp=%.argp.tmp:/=%"
@set ".argp.tmp=%.argp.tmp:\=%"
@set ".argp.tmp=%.argp.tmp:-=%"
@set ".argp.tmp=%.argp.tmp:,=%"
@set ".argp.tmp=%.argp.tmp:.=%"
@set ".argp.tmp=%.argp.tmp:_=%"
@set ".argp.tmp=%.argp.tmp: =%"
@set ".argp.tmp=%TEMP%\argp.%.argp.tmp%%random%.tmp"
  @if exist "%.argp.tmp%" (@goto .argp.tmp.new)
@goto :eof

@rem argp.clean([all]): void
@rem   removeParserStateAndTemporaryFile(alsoResults)
:.argp.clean
  @if defined .argp.tmp (@del "%.argp.tmp%" >NUL 2>NUL)
  @if "%~1" == "all" (@for %%P in (argv[ argk[) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V=")
  @if "%~1" == "all" (@set "argc=")
@for /f "delims==" %%V in ('@set .argp. 2^>NUL') do @set "%%V="
@goto :eof

@rem argp.parse(args...): goto main
@rem   parseCommandLineArgumentsInCallerFrame(commandLine)
:.argp.parse
@set ".argp.src=%~f0"&@set ".argp.name=%~n0"&@set ".argp.cli="
  @if NOT exist "%~f0" (@for %%E in (.cmd .bat) do @if exist "%~f0%%E" @set ".argp.src=%~f0%%E")
  :.argp.parse.init
@call :.argp.begin
  @if defined .argp.err (@goto .argp.parse.fail)
  :.argp.parse.cap
@call :.argp.cap.pre
@(
  @echo on
  @for %%# in (%%#) do rem # %1 #
) >"%.argp.tmp%"
@call :.argp.cap.post
  @if defined .argp.end (@goto .argp.parse.run)
@shift /1
@goto .argp.parse.cap
  :.argp.parse.run
@call :.argp.step
  @if defined .argp.err (@goto .argp.parse.fail)
  @if defined .argp.done (@goto .argp.parse.done)
@call :%.argp.hit%
  @if defined .argp.halt (@set ".argp.halt="&@goto .std.err.out)
@goto .argp.parse.run
  :.argp.parse.done
  @if defined .argp.cli (@echo(argc=%argc%&@call :.argp.clean&@set "ERRORLEVEL=0"&@goto .std.err.out)
@call :.argp.clean
@goto main
  :.argp.parse.fail
@call :.argp.fail.out
@goto .std.err.out

@rem argp.next(): void
@rem   returnFromHandlerToParser()
:.argp.next
@goto :eof

@rem argp.stop(): void in env:.argp.halt
@rem   endProgramFromHandler()
:.argp.stop
@call :.argp.clean all
@set ".argp.halt=1"&@goto :eof

@rem argp.take(): goto .argp.ret
@rem   takeValueForHandler()
:.argp.take
@call :.argp.pop
@goto %.argp.ret%

@rem argp.peek(): goto .argp.ret
@rem   lookAtNextWordForHandler()
:.argp.peek
@call :.argp.look
@goto %.argp.ret%

@rem argp.need(): void in env:.argp.halt ERRORLEVEL
@rem   failForMissingValue()
:.argp.need
@call :.argp.need.err
  :.argp.fail
@call :.argp.fail.out
@set ".argp.halt=1"&@goto :eof

@rem std.errOut(): N in env:ERRORLEVEL
@rem   returnFrozenErrorLevel()
:.std.err.out
  @set "ERRORLEVEL="&@call "%WinDir%\System32\cmd.exe" /D /K @exit /B %ERRORLEVEL%
