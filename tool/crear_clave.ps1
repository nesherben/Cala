# Crea la clave de subida a Google Play y android/key.properties, que git no guarda.
# La contrasena se escribe en esta ventana: no se muestra ni se guarda en otro sitio.
param(
  [string]$Store = "$env:USERPROFILE\cala-upload.jks",
  [string]$Props = "$PSScriptRoot\..\android\key.properties",
  [securestring]$Password
)
$ErrorActionPreference = 'Stop'
foreach ($f in $Store, $Props) {
  if (Test-Path $f) { Write-Host "Ya existe $f. No se toca nada."; exit 1 }
}
$keytool = "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe"
if (-not (Test-Path $keytool)) { Write-Host "No encuentro $keytool"; exit 1 }
function Get-Plain([securestring]$s) { (New-Object Net.NetworkCredential('', $s)).Password }
if (-not $Password) {
  $Password = Read-Host 'Contrasena nueva (12 caracteres o mas)' -AsSecureString
  $again = Read-Host 'Repitela' -AsSecureString
  if ((Get-Plain $Password) -cne (Get-Plain $again)) { Write-Host 'No coinciden.'; exit 1 }
}
$plain = Get-Plain $Password
if ($plain -cnotmatch '^[!-~]{12,}$') {
  Write-Host 'Usa 12 o mas letras sin tilde, numeros y signos, sin espacios.'; exit 1
}
try {
  $env:CALA_KEY = $plain
  & $keytool -genkeypair -keystore $Store -storetype PKCS12 -storepass:env CALA_KEY `
    -keyalg RSA -keysize 4096 -validity 10000 -alias upload -dname 'CN=Cala'
  if ($LASTEXITCODE -ne 0) { Write-Host 'No se ha podido crear la clave.'; exit 1 }
} finally { Remove-Item Env:\CALA_KEY -ErrorAction SilentlyContinue }
$safe = $plain.Replace('\', '\\')
[IO.File]::WriteAllLines([IO.Path]::GetFullPath($Props), [string[]]@(
  "storeFile=$($Store.Replace('\', '/'))", "storePassword=$safe",
  'keyAlias=upload', "keyPassword=$safe"))
Write-Host "Hecho: $Store"
Write-Host 'Guarda una copia de ese archivo y la contrasena en un sitio seguro.'
