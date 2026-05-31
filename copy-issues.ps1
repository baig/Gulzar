# ---------------------------------------------------------
# Configuration
# ---------------------------------------------------------
$Upstream = "googlefonts/Gulzar"        # The source repository
$Fork     = "baig/Gulzar"  # Your destination fork
$Limit    = 250                         # Max number of issues to fetch

# ---------------------------------------------------------
# Execution
# ---------------------------------------------------------
Write-Host "Fetching open and closed issues from $Upstream..." -ForegroundColor Cyan

# Fetch issues as JSON and instantly convert them to native PowerShell objects
$IssuesJson = gh issue list --repo $Upstream --state all --limit $Limit --json title,body,state,number
$Issues = $IssuesJson | ConvertFrom-Json

if ($null -eq $Issues -or $Issues.Count -eq 0) {
    Write-Error "No issues found or failed to authenticate with GitHub CLI."
    exit
}

# Sort by original issue number (ascending) to preserve chronological order in your fork
$Issues = $Issues | Sort-Object number

Write-Host "Found $($Issues.Count) issues. Starting migration to $Fork..." -ForegroundColor Cyan
Write-Host "---------------------------------------------------------"

foreach ($Issue in $Issues) {
    # Fallback for empty bodies to prevent the GitHub CLI from opening an interactive editor
    $Body = if ([string]::IsNullOrEmpty($Issue.body)) { "No description provided." } else { $Issue.body }
    
    Write-Host "Copying Upstream #$($Issue.number): $($Issue.title)" -ForegroundColor Yellow
    
    # Create the issue in the fork. This returns the URL of the newly created issue.
    $NewIssueUrl = gh issue create --repo $Fork --title $Issue.title --body $Body
    
    # If the original upstream issue was closed, close the new one immediately
    if ($Issue.state -eq "CLOSED") {
        Write-Host " -> Upstream state was CLOSED. Closing fork issue..." -ForegroundColor Gray
        gh issue close $NewIssueUrl --repo $Fork --reason "completed"
    }
}

Write-Host "---------------------------------------------------------"
Write-Host "Migration complete! All issues copied." -ForegroundColor Green
