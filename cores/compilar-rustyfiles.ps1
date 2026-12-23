# Compila o rustyfiles 1.3.3 com cor nas barras dos discos, pastas ocultas fora dos fixados e recentes, e Visao de Tarefas no Dock.
# Fica numa pasta separada: nao mexe no rustyfiles oficial nem no Defender.
# No fim apaga o codigo, os temporarios e as ferramentas que ELE instalou (o que ja existia no PC fica).
#   -Pasta D:\temp    compila em outro disco
#   -Manter           nao apaga nada no fim
param([string]$Pasta, [switch]$Manter)
$ErrorActionPreference = "Stop"

$patch  = Join-Path $PSScriptRoot "mudancas-rustyfiles.patch"
$work   = Join-Path $env:USERPROFILE "rustyfiles-cores"
$app    = Join-Path $work "programa"
$build  = if ($Pasta) { Join-Path $Pasta "rustyfiles-compilacao" } else { Join-Path $work "compilacao" }
$marks  = Join-Path $work "instalado-pelo-script.txt"   # sobrevive se o script parar no meio
$commit = "48f83e57806906555b5ee7b90ce68cb0fa569a94"   # versao 1.3.3 oficial

function Step($text) { Write-Host "`n== $text" -ForegroundColor Cyan }
function Check($text) { if ($LASTEXITCODE -ne 0) { throw $text } }
function Update-Path {
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                [Environment]::GetEnvironmentVariable("Path", "User") + ";" +
                (Join-Path $env:USERPROFILE ".cargo\bin")
}
function Has($name) { [bool](Get-Command $name -ErrorAction SilentlyContinue) }
function Mark($name) { Add-Content -Path $marks -Value $name }
function Marked($name) { (Test-Path $marks) -and (@(Get-Content $marks) -contains $name) }
$vsDir   = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer"
$vswhere = Join-Path $vsDir "vswhere.exe"
function Get-AnyBuildTools {
    if (Test-Path $vswhere) { & $vswhere -all -products Microsoft.VisualStudio.Product.BuildTools -property installationPath }
}
function Get-BuildTools {
    if (Test-Path $vswhere) {
        & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    }
}

if (-not (Test-Path $patch)) { throw "Deixe o arquivo mudancas-rustyfiles.patch na mesma pasta deste script." }
New-Item -ItemType Directory $work, $build -Force | Out-Null
$build = (Resolve-Path $build).ProviderPath
$src   = Join-Path $build "codigo"
$disk  = $build.Substring(0, 1)
$free  = (Get-PSDrive $disk).Free / 1GB
# (rodando de novo, o grosso ja esta em disco)
$need  = if (Test-Path (Join-Path $src "target\release\rustyfiles.exe")) { 5 } else { 30 }
if ($free -lt $need) { throw ("Precisa de uns {2} GB livres no disco {0}; ha {1:N0} GB. Use -Pasta para compilar em outro disco." -f $disk, $free, $need) }

Step "1/6 Ferramentas"
Update-Path
if (-not (Has git)) {
    Mark "git"
    winget install --id Git.Git -e --source winget
    Update-Path
}
if (-not (Get-BuildTools)) {
    # so sera removido no fim se nao havia nenhum Build Tools antes
    if (-not (Get-AnyBuildTools)) { Mark "cpp" }
    Write-Host "Instalando as ferramentas de C++ da Microsoft (alguns GB). O Windows vai pedir permissao."
    winget install --id Microsoft.VisualStudio.2022.BuildTools -e --source winget --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
    if (-not (Get-BuildTools)) { throw "As ferramentas de C++ nao foram instaladas. Reinicie o PC e rode de novo." }
}
if (-not (Has rustup)) {
    Mark "rust"
    winget install --id Rustlang.Rustup -e --source winget
    Update-Path
}
if (-not (Has git) -or -not (Has rustup)) { throw "Git ou Rust nao foi encontrado. Feche o PowerShell, abra de novo e rode outra vez." }
if (-not (Marked "rust") -and -not ((rustup toolchain list) -match "^stable-x86_64-pc-windows-msvc")) { Mark "toolchain" }
rustup toolchain install stable-x86_64-pc-windows-msvc --profile minimal
Check "O Rust nao foi instalado."

# os downloads da compilacao ficam na pasta temporaria, para sumirem com ela
$env:CARGO_HOME = Join-Path $build "cargo"

Step "2/6 Codigo oficial (1.3.3)"
if (-not (Test-Path (Join-Path $src ".git"))) {
    git clone -c core.autocrlf=false -c core.longpaths=true --depth 1 --branch v1.3.3 https://github.com/gelenmedya/rustyfiles $src
    Check "O download do codigo falhou."
}
Push-Location $src
try {
    $head = git rev-parse HEAD
    if ($head -ne $commit) { throw "O codigo baixado nao e o esperado ($head). Parei por seguranca." }

    Step "3/6 Aplicando a mudanca"
    if (git status --porcelain --untracked-files=no) {
        Write-Host "A mudanca ja estava aplicada."
    } else {
        git apply --whitespace=nowarn $patch
        Check "A mudanca nao pode ser aplicada."
    }

    Step "4/6 Compilando (demora; pode passar de 20 minutos)"
    cargo +stable-x86_64-pc-windows-msvc build --release --locked -p rf-app -p rf-dialog -p rf-shellguard
    Check "A compilacao falhou. Mande o erro acima para o Claude."
    # os programas pequenos, a parte: junto com o de cima fariam compilar tudo de novo
    cargo +stable-x86_64-pc-windows-msvc build --release --locked -p rf-launcher --bin directlook
    Check "A compilacao do directlook falhou. Mande o erro acima para o Claude."
    cargo +stable-x86_64-pc-windows-msvc build --release --locked -p rf-elevate
    Check "A compilacao do ajudante falhou. Mande o erro acima para o Claude."
} finally { Pop-Location }

Step "5/6 Montando o programa"
New-Item -ItemType Directory $app -Force | Out-Null
# o programa aberto nao deixa trocar os arquivos dele
function Get-Open { @(Get-Process rustyfiles, directlook, rustyfiles-shellguard -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith("$app\", [StringComparison]::OrdinalIgnoreCase) }) }
while (Get-Open) {
    Write-Host "O 'rustyfiles cores' esta aberto. Feche a janela dele e saia pelo icone perto do relogio." -ForegroundColor Yellow
    Read-Host "Depois aperte Enter para continuar"
}
foreach ($f in "rustyfiles.exe", "directlook.exe", "rustyfiles_dialog.dll", "rustyfiles-shellguard.exe", "rustyfiles-elevated.exe") {
    $from = Join-Path $src "target\release\$f"
    if (-not (Test-Path $from)) { throw "Falta $f. Mande este erro para o Claude." }
    Copy-Item $from $app -Force
}
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath("Desktop")) "rustyfiles cores.lnk"))
$lnk.TargetPath = Join-Path $app "rustyfiles.exe"
$lnk.WorkingDirectory = $app
$lnk.Save()

Step "6/6 Limpeza"
if ($Manter) {
    Write-Host "Nada foi apagado (-Manter)."
} else {
    # um erro na limpeza nao estraga o programa ja pronto
    $ErrorActionPreference = "Continue"
    $env:CARGO_HOME = $null
    if (Marked "toolchain") { rustup toolchain uninstall stable-x86_64-pc-windows-msvc }
    if (Marked "rust") { Write-Host "Removendo o Rust"; rustup self uninstall -y }
    if (Marked "cpp") {
        Write-Host "Removendo as ferramentas de C++ (o Windows vai pedir permissao)"
        foreach ($path in @(Get-AnyBuildTools)) {
            Start-Process -FilePath (Join-Path $vsDir "setup.exe") -ArgumentList "uninstall --installPath `"$path`" --passive --norestart" -Verb RunAs -Wait
        }
    }
    if (Marked "git") { Write-Host "Removendo o Git"; winget uninstall --id Git.Git -e }
    Write-Host "Apagando o codigo e os temporarios"
    cmd /c rd /s /q "\\?\$build"
    $left = @()
    if (Test-Path $build) { $left += $build }
    if ((Marked "cpp") -and (Get-AnyBuildTools)) { $left += "Visual Studio Build Tools (remova em Configuracoes, Aplicativos)" }
    if ($left) { Write-Warning ("Sobrou: " + ($left -join "; ")) } else { Remove-Item $marks -ErrorAction SilentlyContinue }
    $size = (Get-ChildItem $app -Recurse -File | Measure-Object Length -Sum).Sum / 1MB
    Write-Host ("Ficou so o programa: {0:N0} MB em {1}" -f $size, $app)
}

Write-Host "`nPronto! Feche o rustyfiles oficial e abra o atalho 'rustyfiles cores' na area de trabalho." -ForegroundColor Green
