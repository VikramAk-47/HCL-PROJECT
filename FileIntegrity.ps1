
# PROJECT NO. 14
# FILE-INTEGRITY VERIFICATION
# Using Windows PowerShell

$Project = "C:\FileIntegrityProject"
$Folder = "$Project\SampleFiles"
$Baseline = "$Project\Baseline.csv"
$Report = "$Project\VerificationReport.csv"

function Create-Baseline {

    Write-Host "`nGenerating SHA256 hashes..." -ForegroundColor Cyan

    $Files = Get-ChildItem -Path $Folder -File -Recurse

    $Results = foreach ($File in $Files) {

        $Hash = Get-FileHash -Path $File.FullName -Algorithm SHA256

        [PSCustomObject]@{
            FileName = $File.FullName.Substring($Folder.Length + 1)
            Hash = $Hash.Hash
        }
    }

    $Results | Export-Csv -Path $Baseline -NoTypeInformation

    Write-Host "Baseline created successfully!" -ForegroundColor Green
    Write-Host "Original hashes saved in Baseline.csv"
}

function Verify-Files {

    if (!(Test-Path $Baseline)) {
        Write-Host "Please create a baseline first!" -ForegroundColor Red
        return
    }

    Write-Host "`nVerifying file integrity..." -ForegroundColor Cyan

    $OldData = Import-Csv $Baseline
    $CurrentFiles = Get-ChildItem -Path $Folder -File -Recurse

    $Results = foreach ($File in $CurrentFiles) {

        $RelativePath = $File.FullName.Substring($Folder.Length + 1)

        $OldFile = $OldData | Where-Object {
            $_.FileName -eq $RelativePath
        } | Select-Object -First 1

        $NewHash = (Get-FileHash $File.FullName -Algorithm SHA256).Hash

        if ($null -eq $OldFile) {
            $Status = "NEW FILE"
        }
        elseif ($OldFile.Hash -eq $NewHash) {
            $Status = "UNCHANGED"
        }
        else {
            $Status = "MODIFIED"
        }

        [PSCustomObject]@{
            FileName = $RelativePath
            Status = $Status
            CurrentHash = $NewHash
        }
    }

    foreach ($OldFile in $OldData) {

        if (!(Test-Path (Join-Path $Folder $OldFile.FileName))) {

            $Results += [PSCustomObject]@{
                FileName = $OldFile.FileName
                Status = "DELETED"
                CurrentHash = "Not Available"
            }
        }
    }

    $Results | Export-Csv -Path $Report -NoTypeInformation

    $Results | Format-Table -AutoSize

    Write-Host "`nVerification completed!" -ForegroundColor Green
    Write-Host "Report saved at: $Report"
}

do {

    Write-Host "`n================================="
    Write-Host " FILE INTEGRITY VERIFICATION"
    Write-Host "================================="
    Write-Host "1. Create Original Hashes"
    Write-Host "2. Verify File Integrity"
    Write-Host "3. Exit"

    $Choice = Read-Host "Enter your choice"

    switch ($Choice) {

        "1" { Create-Baseline }

        "2" { Verify-Files }

        "3" { Write-Host "Project closed." }

        default { Write-Host "Invalid choice!" -ForegroundColor Red }
    }

} while ($Choice -ne "3")
