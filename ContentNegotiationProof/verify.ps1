param (
    [string[]]$Frameworks = @("net5.0", "net6.0", "net7.0", "net8.0")
)

# Function to check if a port is in use (simple wait loop)
function Wait-ForServer {
    param($url)
    $retries = 60 # 30 seconds
    while ($retries -gt 0) {
        try {
            $request = [System.Net.WebRequest]::Create($url)
            $request.Timeout = 1000
            $request.Method = "GET" # Use GET to be safe, HEAD might be 405
            try {
                $tryResponse = $request.GetResponse()
                $tryResponse.Close()
                return $true
            } catch [System.Net.WebException] {
                # If we get a response (even 404/500), server is up
                if ($_.Response) {
                    $_.Response.Close()
                    return $true
                }
                # Connection refused etc.
            }
        } catch {
            # General errors
        }
        Start-Sleep -Milliseconds 500
        $retries--
    }
    return $false
}

foreach ($tfm in $Frameworks) {
    Write-Host "Verifying $tfm..." -ForegroundColor Cyan
    
    # Start the app in background
    # Use --no-launch-profile to ignore launchSettings.json and enforce our URL
    $process = Start-Process -FilePath "dotnet" -ArgumentList "run --framework $tfm --no-launch-profile --urls http://localhost:5234" -PassThru -NoNewWindow -WorkingDirectory "ContentNegotiationProof"
    
    # Wait for startup
    if (Wait-ForServer "http://localhost:5234/Data") {
        try {
            # Make request acting like browser with specific header from issue description
            $uri = "http://localhost:5234/Data" 
            
            # Use HttpClient to have more control if Invoke-WebRequest is quirky, but IWR is fine.
            # "Accept: application/json, text/plain, */*"
            $headers = @{
                "Accept" = "application/json, text/plain, */*"
                "User-Agent" = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
            }

            $response = Invoke-WebRequest -Uri $uri -Headers $headers -Method Get -ErrorAction Stop
            
            # Content-Type might include charset, so we check using -like
            $contentType = $response.Headers["Content-Type"]
            $content = $response.Content

            Write-Host "[$tfm] Response Content-Type: $contentType"
            Write-Host "[$tfm] Response Body: $content"

            # StringOutputFormatter produces text/plain
            # System.Text.Json produces application/json
            
            if ($contentType -like "text/plain*") {
                Write-Host "[$tfm] RESULT: CONFIRMED. Server returned text/plain despite Accept: application/json being present." -ForegroundColor Green
                Write-Host "       This confirms that StringOutputFormatter ran first for string return type."
            } 
            elseif ($contentType -like "application/json*") {
                 Write-Host "[$tfm] RESULT: FAILED. Server returned JSON." -ForegroundColor Red
            }
            else {
                Write-Host "[$tfm] RESULT: UNEXPECTED Content-Type." -ForegroundColor Yellow
            }

        }
        catch {
            Write-Host "[$tfm] Request Failed: $_" -ForegroundColor Red
        }
    } else {
        Write-Host "[$tfm] Failed to start server or server is not responding." -ForegroundColor Red
    }

    # Cleanup
    if (!$process.HasExited) {
        Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
    }
    # Ensure dotnet child processes are killed if any (sometimes start-process dotnet run spawns a child app process)
    # But usually stopping the main dotnet process is enough for 'dotnet run' unless -d is used.
    
    Write-Host "----------------------------------------"
    Start-Sleep -Seconds 2 # Cooldown
}
