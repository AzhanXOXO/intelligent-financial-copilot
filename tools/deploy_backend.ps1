param(
    [string]$BackendPath = 'D:\XAMPP\htdocs\intelligent_financial_copilot_api',
    [switch]$InitializeDatabase
)
$ErrorActionPreference = 'Stop'
$sourceDirectory = Join-Path $PSScriptRoot '..\backend'
New-Item -ItemType Directory -Path $BackendPath -Force | Out-Null
# Copy source files without deleting the machine-local protected config/local.php.
Get-ChildItem -LiteralPath $sourceDirectory -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $BackendPath -Recurse -Force
}
if ($InitializeDatabase) {
    & 'D:\XAMPP\php\php.exe' (Join-Path $BackendPath 'setup.php')
    if ($LASTEXITCODE -ne 0) { throw 'Database setup failed.' }
}
Write-Output "API source deployed to $BackendPath"
