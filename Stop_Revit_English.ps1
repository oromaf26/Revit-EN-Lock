# Signal the running Revit-EN-Lock instance without killing unrelated PowerShell.
try {
    $signal = [System.Threading.EventWaitHandle]::OpenExisting('Local\BES_Revit_EN_Lock_Stop')
    try {
        [void]$signal.Set()
        Write-Host 'Revit-EN-Lock: stop requested.'
    }
    finally { $signal.Dispose() }
}
catch [System.Threading.WaitHandleCannotBeOpenedException] {
    Write-Host 'Revit-EN-Lock is not running.'
}
