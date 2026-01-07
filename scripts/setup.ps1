Write-Host "=== Step 1: Internet Check ==="
if (!(Test-Connection -ComputerName google.com -Count 2 -Quiet)) {
    Write-Host "❌ No Internet"
    exit 1
}
Write-Host "✅ Internet OK"

Write-Host "=== Step 2: Docker Check ==="
docker version | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Docker Desktop not running"
    exit 1
}
Write-Host "✅ Docker OK"

Write-Host "=== Step 3: Remove old containers ==="
docker rm -f jenkins-container devops-container 2>$null

Write-Host "=== Step 4: Start Jenkins ==="
docker run -d `
 -p 8080:8080 -p 50000:50000 `
 --name jenkins-container `
 -v jenkins_home:/var/jenkins_home `
 -v //var/run/docker.sock:/var/run/docker.sock `
 jenkins/jenkins:lts

Write-Host "✅ Jenkins running at http://localhost:8080"

Write-Host "=== Step 5: Build Flask App ==="
docker build -t devops-app -f docker/Dockerfile .

Write-Host "=== Step 6: Run Flask App ==="
docker run -d -p 5000:5000 --name devops-container devops-app

Write-Host "✅ Flask running at http://localhost:5000"
Write-Host "=== DONE ==="
