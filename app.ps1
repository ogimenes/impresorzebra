Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# --- Configurações da Impressora ---
$ip = "192.168.127.34"
$port = 9100

# --- Interface Visual ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "Zebra Barcode - 9x4cm Ajustado"
$form.Size = New-Object System.Drawing.Size(400,320)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"

$labelTexto = New-Object System.Windows.Forms.Label
$labelTexto.Text = "Nome do Produto:"
$labelTexto.Location = New-Object System.Drawing.Point(20,20)
$labelTexto.AutoSize = $true
$form.Controls.Add($labelTexto)

$inputTexto = New-Object System.Windows.Forms.TextBox
$inputTexto.Location = New-Object System.Drawing.Point(20,40)
$inputTexto.Width = 340
$form.Controls.Add($inputTexto)

$labelValor = New-Object System.Windows.Forms.Label
$labelValor.Text = "Código (Ex: *123*):"
$labelValor.Location = New-Object System.Drawing.Point(20,80)
$labelValor.AutoSize = $true
$form.Controls.Add($labelValor)

$inputValor = New-Object System.Windows.Forms.TextBox
$inputValor.Location = New-Object System.Drawing.Point(20,100)
$inputValor.Width = 340
$form.Controls.Add($inputValor)

$btnImprimir = New-Object System.Windows.Forms.Button
$btnImprimir.Text = "IMPRIMIR ETIQUETA"
$btnImprimir.Location = New-Object System.Drawing.Point(20,160)
$btnImprimir.Width = 340
$btnImprimir.Height = 60
$btnImprimir.BackColor = "LimeGreen"
$btnImprimir.Font = New-Object System.Drawing.Font("Arial", 11, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($btnImprimir)

# --- Lógica de Impressão ---
$btnImprimir.Add_Click({
    $txt = $inputTexto.Text.ToUpper()
    $val = $inputValor.Text 
    
    # --- AJUSTES DE POSICIONAMENTO ---
    $margemTexto = 40 
    # Agora em 120 (40 margem original + 40 anterior + 40 novos) = +1.5cm da borda total
    $margemBarra = 120 

    $fontSize = 55
    if ($txt.Length -gt 20) { $fontSize = 35 }

    $header = "^XA^CI28"
    
    # Texto permanece centralizado na área de 640
    $blocoTexto = "^CF0,$fontSize,$fontSize^FO$margemTexto,40^FB640,2,0,C^FD$txt^FS"
    
    # --- ALTERAÇÕES NO CÓDIGO DE BARRAS ---
    # ^BY2 -> Reduz a largura das barras (deixa menos comprido)
    # ^BCN,80 -> Aumenta a altura para 80 (deixa mais alto)
    # ^FB560 -> Ajuste da largura do bloco para não vazar da etiqueta
    $corpoZPL = "$blocoTexto^FO$margemBarra,150^BY2^BCN,80,Y,N,N^FD$val^FS"
    
    $footer = "^XZ"

    $zplFinal = $header + $corpoZPL + $footer

    try {
        $socket = New-Object System.Net.Sockets.TCPClient($ip, $port)
        $stream = $socket.GetStream()
        $writer = New-Object System.IO.StreamWriter($stream)
        $writer.Write($zplFinal)
        $writer.Flush()
        $writer.Close()
        $socket.Close()
    } catch {
        [System.Windows.Forms.MessageBox]::Show("Erro: $($_.Exception.Message)")
    }
})

$form.ShowDialog() | Out-Null
