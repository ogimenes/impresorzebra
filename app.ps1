Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$ip = "192.168.127.34"

# --- Interface Principal ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "Zebra Pro Designer + Preview"
$form.Size = New-Object System.Drawing.Size(850,550)
$form.StartPosition = "CenterScreen"
$form.BackColor = "#f0f0f0"

# Painel de Controles (Esquerda)
$panel = New-Object System.Windows.Forms.Panel
$panel.Size = New-Object System.Drawing.Size(350,500)
$panel.Dock = "Left"
$form.Controls.Add($panel)

# Campo de Texto
$labelT = New-Object System.Windows.Forms.Label
$labelT.Text = "Conteúdo da Etiqueta:"; $labelT.Location = New-Object System.Drawing.Point(20,10); $labelT.Width = 200
$panel.Controls.Add($labelT)

$inputTexto = New-Object System.Windows.Forms.TextBox
$inputTexto.Location = New-Object System.Drawing.Point(20,30); $inputTexto.Width = 310; $inputTexto.Height = 100
$inputTexto.Multiline = $true; $inputTexto.AcceptsReturn = $true
$panel.Controls.Add($inputTexto)

# Configurações
$chkNegrito = New-Object System.Windows.Forms.CheckBox
$chkNegrito.Text = "Negrito (Fonte D)"; $chkNegrito.Location = New-Object System.Drawing.Point(25,140)
$panel.Controls.Add($chkNegrito)

$chkInverter = New-Object System.Windows.Forms.CheckBox
$chkInverter.Text = "Inverter Cores"; $chkInverter.Location = New-Object System.Drawing.Point(170,140)
$panel.Controls.Add($chkInverter)

$labelF = New-Object System.Windows.Forms.Label
$labelF.Text = "Tam. Fonte:"; $labelF.Location = New-Object System.Drawing.Point(20,180); $labelF.Width = 70
$panel.Controls.Add($labelF)

$numFonte = New-Object System.Windows.Forms.NumericUpDown
$numFonte.Location = New-Object System.Drawing.Point(95,178); $numFonte.Value = 40; $numFonte.Width = 50
$panel.Controls.Add($numFonte)

# Botão Preview
$btnPreview = New-Object System.Windows.Forms.Button
$btnPreview.Text = "ATUALIZAR PREVIEW"; $btnPreview.Location = New-Object System.Drawing.Point(20,230); $btnPreview.Width = 310; $btnPreview.Height = 40
$btnPreview.BackColor = "White"
$panel.Controls.Add($btnPreview)

# Botão Imprimir
$btnImprimir = New-Object System.Windows.Forms.Button
$btnImprimir.Text = "IMPRIMIR AGORA"; $btnImprimir.Location = New-Object System.Drawing.Point(20,280); $btnImprimir.Width = 310; $btnImprimir.Height = 80
$btnImprimir.BackColor = "#28a745"; $btnImprimir.ForeColor = "White"; $btnImprimir.Font = New-Object System.Drawing.Font("Arial", 12, [System.Drawing.FontStyle]::Bold)
$panel.Controls.Add($btnImprimir)

# --- Área de Preview (Direita) ---
$pictureBox = New-Object System.Windows.Forms.PictureBox
$pictureBox.Location = New-Object System.Drawing.Point(370,30)
$pictureBox.Size = New-Object System.Drawing.Size(430,300) # Proporção aproximada de 9x4
$pictureBox.BorderStyle = "FixedSingle"
$pictureBox.SizeMode = "Zoom"
$pictureBox.BackColor = "White"
$form.Controls.Add($pictureBox)

$labelStatus = New-Object System.Windows.Forms.Label
$labelStatus.Text = "Visualize antes de imprimir ->"; $labelStatus.Location = New-Object System.Drawing.Point(370,340); $labelStatus.Width = 400
$form.Controls.Add($labelStatus)

# --- Lógica de Geração ZPL ---
function Gerar-ZPL {
    $raw = $inputTexto.Text.ToUpper().Trim()
    $zplTexto = $raw -replace "`r`n", "\&"
    $zplTexto = $zplTexto -replace "`n", "\&"
    $size = $numFonte.Value
    $fonte = if($chkNegrito.Checked) { "D" } else { "0" }
    
    $efeito = ""
    if($chkInverter.Checked) { $efeito = "^FO0,0^GB720,320,320^FS^FR" }
    
    return "^XA^CI28${efeito}^CF${fonte},${size},${size}^FO40,60^FB640,5,0,C^FD${zplTexto}^FS^XZ"
}

# --- Evento de Preview ---
$btnPreview.Add_Click({
    $labelStatus.Text = "Carregando preview..."
    try {
        $zpl = Gerar-ZPL
        # API do Labelary (9x4cm em 203dpi = ~3.5x1.5 polegadas)
        $url = "http://api.labelary.com/v1/printers/8dpmm/labels/3.5x1.5/0/$zpl"
        $webclient = New-Object System.Net.WebClient
        $imageBytes = $webclient.DownloadData($url)
        $ms = New-Object System.IO.MemoryStream($imageBytes, 0, $imageBytes.Length)
        $pictureBox.Image = [System.Drawing.Image]::FromStream($ms)
        $labelStatus.Text = "Preview atualizado!"
    } catch {
        $labelStatus.Text = "Erro ao carregar preview (Verifique a internet)."
    }
})

# --- Evento de Impressão ---
$btnImprimir.Add_Click({
    try {
        $zpl = Gerar-ZPL
        $socket = New-Object System.Net.Sockets.TCPClient($ip, 9100)
        $stream = $socket.GetStream()
        $writer = New-Object System.IO.StreamWriter($stream)
        $writer.Write($zpl)
        $writer.Flush(); $writer.Close(); $socket.Close()
        [System.Windows.Forms.MessageBox]::Show("Enviado para $ip")
    } catch { [System.Windows.Forms.MessageBox]::Show("Erro: $($_.Exception.Message)") }
})

$form.ShowDialog() | Out-Null
