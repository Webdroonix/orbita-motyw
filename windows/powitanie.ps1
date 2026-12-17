# Orbita – powitanie po włączeniu komputera (planeta, krążący księżyc, „Dzień dobry”, w święta śnieg). © 2026 Webdroonix
#   powitanie.ps1            pokaż (ok. 4 s, kliknięcie / klawisz zamyka)
#   powitanie.ps1 -Zrzut x.png [-Swieta]   zapisz obraz bez pokazywania (test / podgląd)
param([string]$Zrzut, [switch]$Swieta, [switch]$BezDzwieku)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$Tu = Split-Path -Parent $MyInvocation.MyCommand.Path

$teraz = Get-Date
$swieta = $Swieta -or ($teraz.Month -eq 12) -or ($teraz.Month -eq 1 -and $teraz.Day -le 6)
$imie = $null
try { $imie = ((Get-LocalUser -Name $env:USERNAME).FullName -split '\s+')[0] } catch { }
if (-not $imie) { $imie = $env:USERNAME }
$h = $teraz.Hour
$pow = if ($h -lt 5) { 'Dobranoc' } elseif ($h -lt 18) { 'Dzień dobry' } else { 'Dobry wieczór' }
$pl = [Globalization.CultureInfo]::GetCultureInfo('pl-PL')
$data = $teraz.ToString('dddd, d MMMM', $pl)
$zyczenia = if (($teraz.Month -eq 12 -and $teraz.Day -eq 31) -or ($teraz.Month -eq 1 -and $teraz.Day -le 6)) { '🎆 Szczęśliwego Nowego Roku!' } elseif ($swieta) { '🎄 Wesołych Świąt!' } else { '' }

[xml]$x = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
  WindowStyle="None" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False"
  ResizeMode="NoResize" WindowStartupLocation="CenterScreen" Opacity="0" Width="1600" Height="900">
  <Grid x:Name="Root">
    <Grid.Background>
      <RadialGradientBrush Center="0.5,0.45" RadiusX="0.75" RadiusY="0.9">
        <GradientStop Color="#F21A1040" Offset="0"/><GradientStop Color="#F70A0B1E" Offset="0.55"/><GradientStop Color="#FA05060F" Offset="1"/>
      </RadialGradientBrush>
    </Grid.Background>
    <Canvas x:Name="Gwiazdy"/>
    <Canvas x:Name="Snieg"/>
    <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center">
      <Canvas x:Name="Scena" Width="420" Height="300">
        <Ellipse Canvas.Left="60" Canvas.Top="0" Width="300" Height="300">
          <Ellipse.Fill><RadialGradientBrush><GradientStop Color="#668B5CF6" Offset="0"/><GradientStop Color="#228B5CF6" Offset="0.55"/><GradientStop Color="#008B5CF6" Offset="1"/></RadialGradientBrush></Ellipse.Fill>
        </Ellipse>
        <Ellipse x:Name="OrbitaTyl" Canvas.Left="20" Canvas.Top="110" Width="380" Height="80" StrokeThickness="2.5" RenderTransformOrigin="0.5,0.5">
          <Ellipse.Stroke><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#CC22D3EE" Offset="0"/><GradientStop Color="#CCE879F9" Offset="1"/></LinearGradientBrush></Ellipse.Stroke>
          <Ellipse.RenderTransform><RotateTransform Angle="-14"/></Ellipse.RenderTransform>
        </Ellipse>
        <Ellipse x:Name="Planeta" Canvas.Left="140" Canvas.Top="80" Width="140" Height="140">
          <Ellipse.Fill><RadialGradientBrush GradientOrigin="0.32,0.28" Center="0.4,0.35" RadiusX="0.75" RadiusY="0.75">
            <GradientStop Color="#FFE9D5FF" Offset="0"/><GradientStop Color="#FFA78BFA" Offset="0.25"/><GradientStop Color="#FF7C3AED" Offset="0.6"/><GradientStop Color="#FF2E1065" Offset="1"/>
          </RadialGradientBrush></Ellipse.Fill>
          <Ellipse.Effect><DropShadowEffect Color="#8B5CF6" BlurRadius="60" ShadowDepth="0" Opacity="0.9"/></Ellipse.Effect>
        </Ellipse>
        <Path x:Name="OrbitaPrzod" StrokeThickness="2.5" RenderTransformOrigin="0.5,0.5" Canvas.Left="0" Canvas.Top="0"
              Data="M 20,150 A 190,40 0 0 0 400,150">
          <Path.Stroke><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FF22D3EE" Offset="0"/><GradientStop Color="#FFE879F9" Offset="1"/></LinearGradientBrush></Path.Stroke>
          <Path.RenderTransform><RotateTransform Angle="-14" CenterX="210" CenterY="150"/></Path.RenderTransform>
        </Path>
        <Ellipse x:Name="Ksiezyc" Width="22" Height="22">
          <Ellipse.Fill><RadialGradientBrush GradientOrigin="0.35,0.3"><GradientStop Color="#FFFFFFFF" Offset="0"/><GradientStop Color="#FF67E8F9" Offset="0.5"/><GradientStop Color="#FF0891B2" Offset="1"/></RadialGradientBrush></Ellipse.Fill>
          <Ellipse.Effect><DropShadowEffect Color="#22D3EE" BlurRadius="25" ShadowDepth="0" Opacity="1"/></Ellipse.Effect>
        </Ellipse>
      </Canvas>
      <TextBlock Text="Orbita" FontFamily="Segoe UI Variable Display, Segoe UI" FontWeight="Bold" FontSize="84" HorizontalAlignment="Center" Margin="0,6,0,0">
        <TextBlock.Foreground><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#FF22D3EE" Offset="0"/><GradientStop Color="#FFA78BFA" Offset="0.5"/><GradientStop Color="#FFE879F9" Offset="1"/></LinearGradientBrush></TextBlock.Foreground>
      </TextBlock>
      <TextBlock x:Name="Witaj" FontFamily="Segoe UI Variable Display, Segoe UI" FontSize="34" Foreground="#FFE9E8F5" HorizontalAlignment="Center" Margin="0,4,0,0"/>
      <TextBlock x:Name="Data" FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="20" Foreground="#FF9EA0C8" HorizontalAlignment="Center" Margin="0,8,0,0"/>
      <TextBlock x:Name="Zyczenia" FontFamily="Segoe UI Variable Display, Segoe UI Emoji, Segoe UI" FontSize="26" Foreground="#FFFCD34D" HorizontalAlignment="Center" Margin="0,18,0,0"/>
    </StackPanel>
  </Grid>
</Window>
"@
$okno = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
$el = @{}; foreach ($n in 'Root','Gwiazdy','Snieg','Scena','Ksiezyc','Planeta','OrbitaPrzod','Witaj','Data','Zyczenia') { $el[$n] = $okno.FindName($n) }
$el.Witaj.Text = "$pow, $imie"
$el.Data.Text = $data.Substring(0, 1).ToUpper() + $data.Substring(1)
$el.Zyczenia.Text = $zyczenia
if (-not $zyczenia) { $el.Zyczenia.Visibility = 'Collapsed' }

if ($Zrzut) { $SZER = 1600; $WYS = 900 } else {
  $SZER = [System.Windows.SystemParameters]::PrimaryScreenWidth; $WYS = [System.Windows.SystemParameters]::PrimaryScreenHeight
  $okno.Width = $SZER; $okno.Height = $WYS; $okno.Left = 0; $okno.Top = 0; $okno.WindowStartupLocation = 'Manual'
}
$rnd = New-Object Random 2026
for ($i = 0; $i -lt 160; $i++) {
  $s = New-Object System.Windows.Shapes.Ellipse; $r = 0.6 + $rnd.NextDouble() * 1.8
  $s.Width = $r; $s.Height = $r; $s.Fill = [System.Windows.Media.Brushes]::White; $s.Opacity = 0.25 + $rnd.NextDouble() * 0.6
  [System.Windows.Controls.Canvas]::SetLeft($s, $rnd.NextDouble() * $SZER); [System.Windows.Controls.Canvas]::SetTop($s, $rnd.NextDouble() * $WYS)
  [void]$el.Gwiazdy.Children.Add($s)
}
$platki = @()
if ($swieta) {
  for ($i = 0; $i -lt 90; $i++) {
    $s = New-Object System.Windows.Shapes.Ellipse; $r = 2 + $rnd.NextDouble() * 5
    $s.Width = $r; $s.Height = $r; $s.Fill = [System.Windows.Media.Brushes]::White; $s.Opacity = 0.5 + $rnd.NextDouble() * 0.5
    $p = [pscustomobject]@{ e = $s; x = $rnd.NextDouble() * $SZER; y = $rnd.NextDouble() * $WYS; v = 0.6 + $rnd.NextDouble() * 1.6; f = $rnd.NextDouble() * 6.28 }
    [void]$el.Snieg.Children.Add($s); $platki += $p
  }
}
# księżyc na orbicie (elipsa 190×40 nachylona o −14°), za planetą gdy jest „z tyłu”
$kat = -14 * [Math]::PI / 180
function Ustaw([double]$t) {
  $ox = 190 * [Math]::Cos($t); $oy = 40 * [Math]::Sin($t)
  $x = 210 + $ox * [Math]::Cos($kat) - $oy * [Math]::Sin($kat); $y = 150 + $ox * [Math]::Sin($kat) + $oy * [Math]::Cos($kat)
  [System.Windows.Controls.Canvas]::SetLeft($el.Ksiezyc, $x - 11); [System.Windows.Controls.Canvas]::SetTop($el.Ksiezyc, $y - 11)
  [System.Windows.Controls.Panel]::SetZIndex($el.Ksiezyc, $(if ([Math]::Sin($t) -lt 0) { 0 } else { 10 }))
  [System.Windows.Controls.Panel]::SetZIndex($el.Planeta, 5); [System.Windows.Controls.Panel]::SetZIndex($el.OrbitaPrzod, 6)
}
function Snieg([int]$krok) {
  foreach ($p in $platki) {
    $p.y += $p.v * $krok; $p.f += 0.02 * $krok
    if ($p.y -gt $WYS + 10) { $p.y = -10; $p.x = $rnd.NextDouble() * $SZER }
    [System.Windows.Controls.Canvas]::SetLeft($p.e, $p.x + [Math]::Sin($p.f) * 12); [System.Windows.Controls.Canvas]::SetTop($p.e, $p.y)
  }
}

if ($Zrzut) {
  Ustaw 0.9; Snieg 0
  $el.Root.Width = $SZER; $el.Root.Height = $WYS
  $okno.Content = $null
  $el.Root.Measure((New-Object System.Windows.Size $SZER, $WYS)); $el.Root.Arrange((New-Object System.Windows.Rect 0, 0, $SZER, $WYS)); $el.Root.UpdateLayout()
  $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap $SZER, $WYS, 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32)
  $bmp.Render($el.Root)
  $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bmp))
  $f = [IO.File]::Create($Zrzut); $enc.Save($f); $f.Close()
  Write-Host "zrzut: $Zrzut"
  return
}

$start = [DateTime]::Now
$t0 = 0.9
Ustaw $t0
$zegar = New-Object System.Windows.Threading.DispatcherTimer
$zegar.Interval = [TimeSpan]::FromMilliseconds(16)
$zegar.Add_Tick({
  $s = ([DateTime]::Now - $start).TotalSeconds
  Ustaw ($t0 + $s * 1.7); Snieg 1
  if ($s -lt 0.6) { $okno.Opacity = $s / 0.6 } elseif ($s -gt 3.6) { $okno.Opacity = [Math]::Max(0, 1 - ($s - 3.6) / 0.7) } else { $okno.Opacity = 1 }
  if ($s -gt 4.3) { $zegar.Stop(); $okno.Close() }
})
$zamknij = { if (([DateTime]::Now - $start).TotalSeconds -lt 3.6) { $script:start = [DateTime]::Now.AddSeconds(-3.6) } }
$okno.Add_MouseDown($zamknij); $okno.Add_KeyDown($zamknij)
$okno.Add_ContentRendered({
  $zegar.Start()
  $wav = Join-Path $Tu 'orbita-start.wav'
  if (-not $BezDzwieku -and (Test-Path $wav)) { try { (New-Object System.Media.SoundPlayer $wav).Play() } catch { } }
})
[void]$okno.ShowDialog()
