Set-Location "D:\Per\Learn\HV\HeroX-Submission\terraform-nodejs-ecommerce"

$Root = ".\security-improvements\v1.1\backend"
$Failures = 0

function Check {
    param(
        [string]$Name,
        [bool]$Passed
    )

    if ($Passed) {
        Write-Host "PASS: $Name" -ForegroundColor Green
    }
    else {
        Write-Host "FAIL: $Name" -ForegroundColor Red
        $script:Failures++
    }
}

Write-Host "`n=== 1. JAVASCRIPT SYNTAX ===" -ForegroundColor Cyan

$Files = @(
    "$Root\cart-service\routes\cart.js",
    "$Root\cart-service\middleware\auth.js",
    "$Root\cart-service\middleware\ownership.js",
    "$Root\order-service\routes\orders.js",
    "$Root\order-service\routes\payments.js",
    "$Root\order-service\middleware\auth.js",
    "$Root\order-service\middleware\ownership.js",
    "$Root\product-service\routes\products.js",
    "$Root\product-service\middleware\serviceAuth.js",
    "$Root\product-service\models\Category.js"
)

foreach ($File in $Files) {
    if (-not (Test-Path $File)) {
        Check $File $false
        continue
    }

    node --check $File 2>&1 | Out-Null
    Check $File ($LASTEXITCODE -eq 0)
}

Write-Host "`n=== 2. JWT DEPENDENCIES ===" -ForegroundColor Cyan

foreach ($Service in @("cart-service", "order-service")) {
    $Lock = Get-Content "$Root\$Service\package-lock.json" -Raw |
        ConvertFrom-Json -AsHashtable

    Check "$Service JWT 9.0.2" (
        $Lock.packages['node_modules/jsonwebtoken'].version -eq "9.0.2"
    )

    Check "$Service Mongoose 9.13.6" (
        $Lock.packages['node_modules/mongoose'].version -eq "9.13.6"
    )
}

Write-Host "`n=== 3. SECURITY MIDDLEWARE ===" -ForegroundColor Cyan

$Cart = Get-Content "$Root\cart-service\routes\cart.js" -Raw
$Orders = Get-Content "$Root\order-service\routes\orders.js" -Raw
$Products = Get-Content "$Root\product-service\routes\products.js" -Raw

Check "Cart authentication references" (
    $Cart.Contains("middleware/auth") -and
    $Cart.Contains("middleware/ownership") -and
    $Cart.Contains("auth, ownership")
)

Check "Cart global ownership removed" (
    -not $Cart.Contains("router.use(ownership)")
)

Check "Orders JWT authentication" (
    $Orders.Contains("router.post('/', auth") -and
    $Orders.Contains("router.get('/:id', auth")
)

Check "Orders JWT forwarding" (
    $Orders.Contains("const authHeader = req.get('Authorization')") -and
    $Orders.Contains("getCartDetails(userId, authHeader)") -and
    $Orders.Contains("clearCart(userId, authHeader)")
)

Check "Orders service-token forwarding" (
    $Orders.Contains("'X-Service-Token': serviceToken")
)

Check "Products service authentication" (
    $Products.Contains("router.post('/:id/stock', serviceAuth")
)

Check "Products atomic subtraction" (
    $Products.Contains("findOneAndUpdate") -and
    $Products.Contains("'inventory.stock': { " + '$gte' + ": stock }")
)

Write-Host "`n=== 4. PRIVATE CONFIGURATION ===" -ForegroundColor Cyan

$PrivateDir = "D:\Per\Learn\HV\HeroX-Evidence\private"

foreach ($Service in @("cart-service", "order-service", "product-service")) {
    $EnvPath = Join-Path $PrivateDir "$Service-v11.env"

    Check "$Service private environment exists" (
        Test-Path $EnvPath
    )
}

Write-Host "`n=== 5. ORIGINAL SOURCE ===" -ForegroundColor Cyan

$OriginalChanges = @(git diff --name-only -- backend frontend)

Check "Original tracked application files unchanged" (
    $LASTEXITCODE -eq 0 -and $OriginalChanges.Count -eq 0
)

Write-Host "`n=== VALIDATION SUMMARY ===" -ForegroundColor Cyan

if ($Failures -eq 0) {
    Write-Host "PASS: All automated source checks passed" -ForegroundColor Green
}
else {
    Write-Host "FAIL: $Failures checks require attention" -ForegroundColor Red
}