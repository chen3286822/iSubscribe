param(
    [switch]$SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ==============================================================================
# 1. Path & Toolchain Environment Setup (matches AGENTS.md & build-win.cmd)
# ==============================================================================
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir = [System.IO.Path]::GetFullPath((Join-Path $ScriptDir '..\..'))
if ($RootDir -match '^[a-z]:') {
    $RootDir = $RootDir.Substring(0, 1).ToUpperInvariant() + $RootDir.Substring(1)
}
$AppDir = Join-Path $RootDir 'app'
$PubspecPath = Join-Path $AppDir 'pubspec.yaml'

if (-not (Test-Path -LiteralPath $PubspecPath)) {
    [System.Reflection.Assembly]::LoadWithPartialName('PresentationFramework') | Out-Null
    [System.Windows.MessageBox]::Show(
        "未找到 Flutter 项目：$PubspecPath",
        'iSubscribe 构建工具',
        [System.Windows.MessageBoxButton]::OK,
        [System.Windows.MessageBoxImage]::Error
    ) | Out-Null
    exit 1
}

if (Test-Path -LiteralPath 'E:\Dev\flutter\bin\flutter.bat') {
    $env:FLUTTER_ROOT = 'E:\Dev\flutter'
    if ($env:PATH -notlike 'E:\Dev\flutter\bin;*') {
        $env:PATH = "E:\Dev\flutter\bin;$env:PATH"
    }
}
if (Test-Path -LiteralPath 'E:\Dev\pub-cache') {
    $env:PUB_CACHE = 'E:\Dev\pub-cache'
}
if (-not $env:PUB_HOSTED_URL -and (Test-Path -LiteralPath 'E:\Dev\pub-cache\hosted\pub.flutter-io.cn')) {
    $env:PUB_HOSTED_URL = 'https://pub.flutter-io.cn'
}
if (-not $env:FLUTTER_STORAGE_BASE_URL -and $env:PUB_HOSTED_URL) {
    $env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'
}
if (Test-Path -LiteralPath 'E:\Dev\tmp') {
    $env:TEMP = 'E:\Dev\tmp'
    $env:TMP = 'E:\Dev\tmp'
}

$FlutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
$FlutterReady = ($null -ne $FlutterCmd)

# ==============================================================================
# 2. Inline C# Async Process Runner (C# 5.0 compatible for PowerShell 5.1)
# ==============================================================================
$RunnerSource = @'
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Text;

public sealed class ISubscribeBuildRunner : IDisposable
{
    private readonly ConcurrentQueue<string> _lines = new ConcurrentQueue<string>();
    private Process _process;
    private volatile bool _stdoutDone;
    private volatile bool _stderrDone;
    private volatile bool _killed;
    private DateTime? _exitedAtUtc;

    public bool IsRunning
    {
        get
        {
            if (_process == null)
            {
                return false;
            }
            if (!_process.HasExited)
            {
                return true;
            }
            if (_stdoutDone && _stderrDone)
            {
                return false;
            }
            if (!_exitedAtUtc.HasValue)
            {
                _exitedAtUtc = DateTime.UtcNow;
                return true;
            }
            // Grace window for async stdout/stderr EOF callbacks after process exit.
            return (DateTime.UtcNow - _exitedAtUtc.Value).TotalMilliseconds < 400;
        }
    }

    public int ExitCode
    {
        get
        {
            if (_killed)
            {
                return -1;
            }
            if (_process != null && _process.HasExited)
            {
                return _process.ExitCode;
            }
            return -1;
        }
    }

    public void Start(string workingDir, string command)
    {
        Dispose();
        _stdoutDone = false;
        _stderrDone = false;
        _killed = false;
        _exitedAtUtc = null;

        string ignored;
        while (_lines.TryDequeue(out ignored)) { }

        ProcessStartInfo psi = new ProcessStartInfo();
        psi.FileName = "cmd.exe";
        psi.Arguments = "/d /s /c \"chcp 65001 >nul & " + command + "\"";
        psi.WorkingDirectory = workingDir;
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        psi.RedirectStandardOutput = true;
        psi.RedirectStandardError = true;
        psi.StandardOutputEncoding = Encoding.UTF8;
        psi.StandardErrorEncoding = Encoding.UTF8;

        _process = new Process();
        _process.StartInfo = psi;
        _process.EnableRaisingEvents = true;
        _process.OutputDataReceived += delegate(object sender, DataReceivedEventArgs e)
        {
            if (e.Data == null)
            {
                _stdoutDone = true;
            }
            else
            {
                _lines.Enqueue(e.Data);
            }
        };
        _process.ErrorDataReceived += delegate(object sender, DataReceivedEventArgs e)
        {
            if (e.Data == null)
            {
                _stderrDone = true;
            }
            else
            {
                _lines.Enqueue("[ERR] " + e.Data);
            }
        };

        _process.Start();
        _process.BeginOutputReadLine();
        _process.BeginErrorReadLine();
    }

    public string[] DrainLines()
    {
        List<string> batch = new List<string>();
        string line;
        while (_lines.TryDequeue(out line))
        {
            batch.Add(line);
        }
        return batch.ToArray();
    }

    public void KillTree()
    {
        _killed = true;
        if (_process != null)
        {
            try
            {
                if (!_process.HasExited)
                {
                    ProcessStartInfo ki = new ProcessStartInfo();
                    ki.FileName = "taskkill.exe";
                    ki.Arguments = "/PID " + _process.Id + " /T /F";
                    ki.UseShellExecute = false;
                    ki.CreateNoWindow = true;
                    Process k = Process.Start(ki);
                    if (k != null)
                    {
                        k.WaitForExit(3000);
                        k.Dispose();
                    }
                }
            }
            catch
            {
            }
        }
        _stdoutDone = true;
        _stderrDone = true;
    }

    public void Dispose()
    {
        if (_process != null)
        {
            try
            {
                _process.Dispose();
            }
            catch
            {
            }
            _process = null;
        }
    }
}
'@

if (-not ('ISubscribeBuildRunner' -as [type])) {
    Add-Type -TypeDefinition $RunnerSource -Language CSharp
}

# ==============================================================================
# 3. Load WPF Assemblies & Define Clean XAML UI
# ==============================================================================
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

[xml]$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="iSubscribe Windows 构建工具"
        Width="860" Height="680"
        MinWidth="760" MinHeight="580"
        WindowStartupLocation="CenterScreen"
        Background="#F5F7FA"
        FontFamily="Microsoft YaHei UI, Segoe UI">
    <Window.Resources>
        <Style x:Key="CardBorderStyle" TargetType="Border">
            <Setter Property="Background" Value="#FFFFFF"/>
            <Setter Property="BorderBrush" Value="#E5E7EB"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="CornerRadius" Value="10"/>
            <Setter Property="Padding" Value="14"/>
        </Style>

        <Style x:Key="ActionCardButtonStyle" TargetType="Button">
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Padding" Value="12,12"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bg"
                                Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="10"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bg" Property="Opacity" Value="0.90"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bg" Property="Opacity" Value="0.78"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bg" Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="SecondaryButtonStyle" TargetType="Button">
            <Setter Property="Background" Value="#FFFFFF"/>
            <Setter Property="Foreground" Value="#374151"/>
            <Setter Property="BorderBrush" Value="#D1D5DB"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="12,7"/>
            <Setter Property="FontSize" Value="12.5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="bg"
                                Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="7"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="bg" Property="Background" Value="#F3F4F6"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bg" Property="Background" Value="#E5E7EB"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="bg" Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Margin="18">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <Grid Grid.Row="0" Margin="0,0,0,12">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <StackPanel Grid.Column="0">
                <TextBlock Text="iSubscribe Windows 构建工具"
                           FontSize="20" FontWeight="Bold" Foreground="#111827"/>
                <TextBlock x:Name="txtProjectPath"
                           Text="项目目录"
                           FontSize="12" Foreground="#6B7280" Margin="0,3,0,0"/>
            </StackPanel>
            <Border x:Name="badgeFlutter" Grid.Column="1"
                    Background="#DCFCE7" BorderBrush="#86EFAC" BorderThickness="1"
                    CornerRadius="14" Padding="12,5" VerticalAlignment="Center">
                <TextBlock x:Name="txtFlutterBadge" Text="Flutter 就绪"
                           FontSize="12" FontWeight="SemiBold" Foreground="#166534"/>
            </Border>
        </Grid>

        <!-- Options Card -->
        <Border Grid.Row="1" Style="{StaticResource CardBorderStyle}" Padding="14,10" Margin="0,0,0,12">
            <WrapPanel Orientation="Horizontal" VerticalAlignment="Center">
                <CheckBox x:Name="chkFastMode"
                          Content="快速模式（跳过 pub get / gen-l10n / build_runner）"
                          FontSize="12.5" Foreground="#1F2937"
                          Margin="0,2,20,2" VerticalContentAlignment="Center"/>
                <CheckBox x:Name="chkAutoCloseApp"
                          Content="构建前自动关闭 isubscribe.exe"
                          IsChecked="True"
                          FontSize="12.5" Foreground="#1F2937"
                          Margin="0,2,20,2" VerticalContentAlignment="Center"/>
                <CheckBox x:Name="chkAutoLaunch"
                          Content="构建完成后自动启动应用"
                          FontSize="12.5" Foreground="#1F2937"
                          Margin="0,2,20,2" VerticalContentAlignment="Center"/>
                <CheckBox x:Name="chkVerbose"
                          Content="显示详细编译日志 (-v，含 C++ 编译进度)"
                          IsChecked="True"
                          FontSize="12.5" Foreground="#1F2937"
                          Margin="0,2,0,2" VerticalContentAlignment="Center"/>
            </WrapPanel>
        </Border>

        <!-- Primary Build Actions -->
        <Grid Grid.Row="2" Margin="0,0,0,10">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <Button x:Name="btnRelease" Grid.Column="0" Style="{StaticResource ActionCardButtonStyle}" Background="#007AFF">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="构建 Release 正式包" FontSize="14" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="AOT 优化 · 适合发版" FontSize="11.5" Opacity="0.88" Margin="0,3,0,0" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>

            <Button x:Name="btnDebug" Grid.Column="2" Style="{StaticResource ActionCardButtonStyle}" Background="#10B981">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="构建 Debug 开发包" FontSize="14" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="编译最快 · 日常验证" FontSize="11.5" Opacity="0.88" Margin="0,3,0,0" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>

            <Button x:Name="btnProfile" Grid.Column="4" Style="{StaticResource ActionCardButtonStyle}" Background="#6366F1">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="构建 Profile 性能包" FontSize="14" FontWeight="Bold" HorizontalAlignment="Center"/>
                    <TextBlock Text="性能剖析 · 接近正式" FontSize="11.5" Opacity="0.88" Margin="0,3,0,0" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>

            <Button x:Name="btnHotReload" Grid.Column="6" Style="{StaticResource ActionCardButtonStyle}"
                    Background="#FFFBEB" Foreground="#B45309" BorderBrush="#F59E0B" BorderThickness="1.5">
                <StackPanel HorizontalAlignment="Center">
                    <TextBlock Text="启动开发调试" FontSize="14" FontWeight="Bold" Foreground="#B45309" HorizontalAlignment="Center"/>
                    <TextBlock Text="热重载 · 独立终端" FontSize="11.5" Foreground="#92400E" Margin="0,3,0,0" HorizontalAlignment="Center"/>
                </StackPanel>
            </Button>
        </Grid>

        <!-- Secondary Utility Actions -->
        <Grid Grid.Row="3" Margin="0,0,0,12">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="8"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="8"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="8"/>
                <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>

            <Button x:Name="btnCodegen" Grid.Column="0" Content="仅更新依赖与代码生成" Style="{StaticResource SecondaryButtonStyle}"/>
            <Button x:Name="btnOpenOutput" Grid.Column="2" Content="打开产物目录" Style="{StaticResource SecondaryButtonStyle}"/>
            <Button x:Name="btnClean" Grid.Column="4" Content="清理构建缓存" Style="{StaticResource SecondaryButtonStyle}"/>

            <Button x:Name="btnStop" Grid.Column="6" Content="停止构建" IsEnabled="False"
                    Style="{StaticResource SecondaryButtonStyle}"
                    Foreground="#DC2626" BorderBrush="#FCA5A5" Background="#FEF2F2"/>
            <Button x:Name="btnClearLog" Grid.Column="8" Content="清空日志" Style="{StaticResource SecondaryButtonStyle}"/>
        </Grid>

        <!-- Status & Progress -->
        <Border Grid.Row="4" Style="{StaticResource CardBorderStyle}" Padding="14,10" Margin="0,0,0,10">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
                <Grid Grid.Row="0">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBlock x:Name="txtStatus" Grid.Column="0" Text="就绪，请选择上方操作开始。"
                               FontSize="13" FontWeight="SemiBold" Foreground="#111827"
                               TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="txtElapsed" Grid.Column="1" Text="00:00"
                               FontSize="12.5" FontFamily="Consolas" Foreground="#6B7280"
                               Margin="12,0,0,0"/>
                </Grid>
                <ProgressBar x:Name="progressBar" Grid.Row="1" Height="5" Margin="0,8,0,0"
                             IsIndeterminate="False" Value="0" Maximum="100"
                             Foreground="#007AFF" Background="#E5E7EB" BorderThickness="0"/>
            </Grid>
        </Border>

        <!-- Live Console Output -->
        <Border Grid.Row="5" Background="#111827" CornerRadius="10" Padding="10" BorderBrush="#1F2937" BorderThickness="1">
            <TextBox x:Name="txtLog"
                     Background="Transparent"
                     Foreground="#E5E7EB"
                     BorderThickness="0"
                     FontFamily="Consolas"
                     FontSize="12"
                     IsReadOnly="True"
                     TextWrapping="NoWrap"
                     AcceptsReturn="True"
                     VerticalScrollBarVisibility="Auto"
                     HorizontalScrollBarVisibility="Auto"/>
        </Border>
    </Grid>
</Window>
'@

$Reader = New-Object System.Xml.XmlNodeReader $Xaml
$Window = [Windows.Markup.XamlReader]::Load($Reader)

# ==============================================================================
# 4. Bind Named Controls
# ==============================================================================
$ControlNames = @(
    'txtProjectPath', 'badgeFlutter', 'txtFlutterBadge',
    'chkFastMode', 'chkAutoCloseApp', 'chkAutoLaunch', 'chkVerbose',
    'btnRelease', 'btnDebug', 'btnProfile', 'btnHotReload',
    'btnCodegen', 'btnOpenOutput', 'btnClean', 'btnStop', 'btnClearLog',
    'txtStatus', 'txtElapsed', 'progressBar', 'txtLog'
)

$Controls = @{}
foreach ($Name in $ControlNames) {
    $Found = $Window.FindName($Name)
    if ($null -eq $Found) {
        throw "XAML control not found: $Name"
    }
    $Controls[$Name] = $Found
}

$Controls['txtProjectPath'].Text = "项目路径：$AppDir"
if ($FlutterReady) {
    $Controls['txtFlutterBadge'].Text = "Flutter 就绪"
    $Controls['badgeFlutter'].Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#DCFCE7')
    $Controls['badgeFlutter'].BorderBrush = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#86EFAC')
    $Controls['txtFlutterBadge'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#166534')
} else {
    $Controls['txtFlutterBadge'].Text = "未找到 Flutter"
    $Controls['badgeFlutter'].Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#FEE2E2')
    $Controls['badgeFlutter'].BorderBrush = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#FCA5A5')
    $Controls['txtFlutterBadge'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#991B1B')
}

# ==============================================================================
# 5. State, Helpers & Step Execution Engine
# ==============================================================================
$Runner = New-Object ISubscribeBuildRunner
$Script:IsBuilding = $false
$Script:CancelRequested = $false
$Script:StepQueue = @()
$Script:StepIndex = 0
$Script:CurrentStepFallbackUsed = $false
$Script:BuildStopwatch = New-Object System.Diagnostics.Stopwatch
$Script:ActiveTargetLabel = ''
$Script:ActiveExePath = $null
$Script:LastOutputDir = $null

function Write-Log {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return }
    $LogBox = $Controls['txtLog']
    $CurrentText = $LogBox.Text
    $CurrentLen = if ($null -ne $CurrentText) { $CurrentText.Length } else { 0 }
    if ($CurrentLen -gt 400000) {
        $LogBox.Text = $CurrentText.Substring($CurrentLen - 250000)
    }
    $LogBox.AppendText("$Text`r`n")
    $LogBox.ScrollToEnd()
}

function Set-UiBusy {
    param([bool]$Busy)
    $Script:IsBuilding = $Busy
    foreach ($Key in @('btnRelease', 'btnDebug', 'btnProfile', 'btnCodegen', 'btnClean', 'chkFastMode', 'chkAutoCloseApp', 'chkAutoLaunch', 'chkVerbose')) {
        $Controls[$Key].IsEnabled = (-not $Busy)
    }
    $Controls['btnStop'].IsEnabled = $Busy
    if ($Busy) {
        $Controls['progressBar'].IsIndeterminate = $true
        $Controls['progressBar'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#007AFF')
    } else {
        $Controls['progressBar'].IsIndeterminate = $false
        $Controls['progressBar'].Value = 0
    }
}

function Ensure-AppNotRunning {
    $Procs = @(Get-Process -Name 'isubscribe' -ErrorAction SilentlyContinue)
    if ($Procs.Count -eq 0) {
        return $true
    }
    if ($Controls['chkAutoCloseApp'].IsChecked) {
        foreach ($p in $Procs) {
            try {
                Stop-Process -Id $p.Id -Force -ErrorAction Stop
            } catch {
                Write-Log "[WARN] 无法自动结束 isubscribe.exe (PID=$($p.Id)): $($_.Exception.Message)"
                return $false
            }
        }
        Write-Log '[INFO] 已自动关闭正在运行的 isubscribe.exe。'
        return $true
    } else {
        [System.Windows.MessageBox]::Show(
            '检测到 isubscribe.exe 正在运行，可能会锁定输出文件。请先关闭应用或勾选“构建前自动关闭 isubscribe.exe”。',
            'iSubscribe 构建工具',
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Warning
        ) | Out-Null
        return $false
    }
}

function Start-NextStep {
    if ($Script:StepIndex -ge $Script:StepQueue.Count) {
        $Timer.Stop()
        $Script:BuildStopwatch.Stop()
        $ElapsedStr = $Script:BuildStopwatch.Elapsed.ToString('mm\:ss')
        Set-UiBusy -Busy $false
        $Controls['progressBar'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#10B981')
        $Controls['progressBar'].Value = 100
        $Controls['txtStatus'].Text = "$($Script:ActiveTargetLabel) 完成 · 耗时 $ElapsedStr"
        Write-Log ''
        Write-Log "[SUCCESS] $($Script:ActiveTargetLabel) 完成（总耗时 $ElapsedStr）。"
        if ($Script:ActiveExePath) {
            Write-Log "[OUTPUT] $($Script:ActiveExePath)"
            $Script:LastOutputDir = Split-Path -Parent $Script:ActiveExePath
            if ($Controls['chkAutoLaunch'].IsChecked -and (Test-Path -LiteralPath $Script:ActiveExePath)) {
                Write-Log '[INFO] 正在自动启动应用...'
                Start-Process -FilePath $Script:ActiveExePath -WorkingDirectory (Split-Path -Parent $Script:ActiveExePath)
            }
        }
        return
    }

    $Step = $Script:StepQueue[$Script:StepIndex]
    $Script:CurrentStepFallbackUsed = $false
    $Total = $Script:StepQueue.Count
    $CurrentNum = $Script:StepIndex + 1
    $Controls['txtStatus'].Text = "[$CurrentNum/$Total] $($Step.Name)..."
    Write-Log ''
    Write-Log "=== [$CurrentNum/$Total] $($Step.Name) ==="
    Write-Log "> $($Step.Command)"
    $Runner.Start($AppDir, $Step.Command)
}

function Start-StepPipeline {
    param(
        [string]$Label,
        [array]$Steps,
        [string]$OutputExePath = $null
    )
    if ($Script:IsBuilding) { return }
    if (-not $FlutterReady) {
        [System.Windows.MessageBox]::Show(
            '未检测到 flutter 命令，请检查 E:\Dev\flutter 或系统 PATH 配置。',
            'iSubscribe 构建工具',
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Error
        ) | Out-Null
        return
    }
    if (-not (Ensure-AppNotRunning)) { return }

    $Script:ActiveTargetLabel = $Label
    $Script:StepQueue = @($Steps)
    $Script:StepIndex = 0
    $Script:CancelRequested = $false
    $Script:ActiveExePath = $OutputExePath

    $Controls['txtLog'].Clear()
    Write-Log "[INFO] 开始执行：$Label"
    Write-Log "[INFO] 工作目录：$AppDir"

    Set-UiBusy -Busy $true
    $Script:BuildStopwatch.Restart()
    $Controls['txtElapsed'].Text = '00:00'
    Start-NextStep
    $Timer.Start()
}

function Build-StandardSteps {
    param(
        [string]$Mode,
        [bool]$SkipPrep,
        [bool]$VerboseLog
    )
    $Steps = @()
    if (-not $SkipPrep) {
        $Steps += @{
            Name = '解析依赖 (flutter pub get)'
            Command = 'flutter pub get --offline'
            FallbackCommand = 'flutter pub get'
        }
        $Steps += @{
            Name = '生成多语言资源 (flutter gen-l10n)'
            Command = 'flutter gen-l10n'
            FallbackCommand = $null
        }
        $Steps += @{
            Name = '生成 Drift 数据库代码 (build_runner)'
            Command = 'dart run build_runner build --delete-conflicting-outputs'
            FallbackCommand = $null
        }
    }
    $BuildCmd = "flutter build windows --$($Mode.ToLowerInvariant()) --no-pub"
    if ($VerboseLog) {
        $BuildCmd += ' -v'
    }
    $Steps += @{
        Name = "编译 Windows $Mode 包"
        Command = $BuildCmd
        FallbackCommand = $null
    }
    return ,$Steps
}

function Start-BuildMode {
    param(
        [ValidateSet('Release', 'Debug', 'Profile')]
        [string]$Mode
    )
    $SkipPrep = [bool]$Controls['chkFastMode'].IsChecked
    $VerboseLog = [bool]$Controls['chkVerbose'].IsChecked
    $Steps = Build-StandardSteps -Mode $Mode -SkipPrep $SkipPrep -VerboseLog $VerboseLog
    $ExePath = Join-Path $AppDir "build\windows\x64\runner\$Mode\isubscribe.exe"
    $Tag = if ($SkipPrep) { "构建 $Mode 包（快速模式）" } else { "构建 $Mode 包" }
    Start-StepPipeline -Label $Tag -Steps $Steps -OutputExePath $ExePath
}

# ==============================================================================
# 6. DispatcherTimer Loop (drains output & advances steps safely on UI thread)
# ==============================================================================
$Timer = New-Object System.Windows.Threading.DispatcherTimer
$Timer.Interval = [TimeSpan]::FromMilliseconds(100)
$Timer.Add_Tick({
    try {
        $Lines = $Runner.DrainLines()
        if ($Lines.Length -gt 0) {
            Write-Log ($Lines -join "`r`n")
        }
        $Controls['txtElapsed'].Text = $Script:BuildStopwatch.Elapsed.ToString('mm\:ss')

        if ($Runner.IsRunning) {
            return
        }

        # Drain any final lines after process finished
        $Tail = $Runner.DrainLines()
        if ($Tail.Length -gt 0) {
            Write-Log ($Tail -join "`r`n")
        }

        if ($Script:CancelRequested) {
            $Timer.Stop()
            $Script:BuildStopwatch.Stop()
            Set-UiBusy -Busy $false
            $Controls['progressBar'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#F59E0B')
            $Controls['txtStatus'].Text = "已停止构建 · 耗时 $($Script:BuildStopwatch.Elapsed.ToString('mm\:ss'))"
            Write-Log '[WARN] 用户已手动停止构建。'
            return
        }

        $Code = $Runner.ExitCode
        $Step = $Script:StepQueue[$Script:StepIndex]

        if ($Code -ne 0) {
            if (-not $Script:CurrentStepFallbackUsed -and $Step.FallbackCommand) {
                $Script:CurrentStepFallbackUsed = $true
                Write-Log "[WARN] 离线缓存未命中，自动回退为在线命令：$($Step.FallbackCommand)"
                $Runner.Start($AppDir, $Step.FallbackCommand)
                return
            }

            $Timer.Stop()
            $Script:BuildStopwatch.Stop()
            $ElapsedStr = $Script:BuildStopwatch.Elapsed.ToString('mm\:ss')
            Set-UiBusy -Busy $false
            $Controls['progressBar'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#DC2626')
            $Controls['progressBar'].Value = 100
            $Controls['txtStatus'].Text = "构建失败（退出码 $Code）· 耗时 $ElapsedStr"
            Write-Log ''
            Write-Log "[FAILED] 步骤「$($Step.Name)」执行失败，退出码：$Code。"
            return
        }

        $Script:StepIndex++
        Start-NextStep
    } catch {
        $Timer.Stop()
        $Script:BuildStopwatch.Stop()
        Set-UiBusy -Busy $false
        $ErrMsg = $_.Exception.Message
        $Controls['progressBar'].Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString('#DC2626')
        $Controls['txtStatus'].Text = "执行异常：$ErrMsg"
        Write-Log "[ERROR] $ErrMsg"
        [System.Windows.MessageBox]::Show(
            "构建过程发生异常：$ErrMsg",
            'iSubscribe 构建工具',
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Error
        ) | Out-Null
    }
})

# ==============================================================================
# 7. Button Event Handlers
# ==============================================================================
$Controls['btnRelease'].Add_Click({ Start-BuildMode -Mode 'Release' })
$Controls['btnDebug'].Add_Click({ Start-BuildMode -Mode 'Debug' })
$Controls['btnProfile'].Add_Click({ Start-BuildMode -Mode 'Profile' })

$Controls['btnHotReload'].Add_Click({
    if (-not $FlutterReady) {
        [System.Windows.MessageBox]::Show(
            '未检测到 flutter 命令，请检查 E:\Dev\flutter 或系统 PATH 配置。',
            'iSubscribe 构建工具',
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Error
        ) | Out-Null
        return
    }
    Write-Log '[INFO] 正在独立终端中启动 flutter run -d windows（支持 r 热重载 / R 热重启 / q 退出）...'
    $Controls['txtStatus'].Text = '已打开开发调试终端（flutter run -d windows）'
    Start-Process -FilePath 'cmd.exe' -WorkingDirectory $AppDir -ArgumentList @('/k', 'title iSubscribe Hot Reload && flutter run -d windows')
})

$Controls['btnCodegen'].Add_Click({
    $Steps = @(
        @{
            Name = '解析依赖 (flutter pub get)'
            Command = 'flutter pub get --offline'
            FallbackCommand = 'flutter pub get'
        },
        @{
            Name = '生成多语言资源 (flutter gen-l10n)'
            Command = 'flutter gen-l10n'
            FallbackCommand = $null
        },
        @{
            Name = '生成 Drift 数据库代码 (build_runner)'
            Command = 'dart run build_runner build --delete-conflicting-outputs'
            FallbackCommand = $null
        }
    )
    Start-StepPipeline -Label '更新依赖与代码生成' -Steps $Steps
})

$Controls['btnOpenOutput'].Add_Click({
    $Candidates = @()
    if ($Script:LastOutputDir) { $Candidates += $Script:LastOutputDir }
    $Candidates += @(
        (Join-Path $AppDir 'build\windows\x64\runner\Release'),
        (Join-Path $AppDir 'build\windows\x64\runner\Debug'),
        (Join-Path $AppDir 'build\windows\x64\runner\Profile'),
        (Join-Path $AppDir 'build\windows\x64\runner'),
        $AppDir
    )
    foreach ($Dir in $Candidates) {
        if (Test-Path -LiteralPath $Dir) {
            Start-Process -FilePath 'explorer.exe' -ArgumentList $Dir
            return
        }
    }
})

$Controls['btnClean'].Add_Click({
    if ($Script:IsBuilding) { return }
    $Confirm = [System.Windows.MessageBox]::Show(
        '确定要执行 flutter clean 清理构建缓存吗？下次构建将重新配置 CMake 与编译。',
        '确认清理缓存',
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Question
    )
    if ($Confirm -ne [System.Windows.MessageBoxResult]::Yes) { return }

    $Steps = @(
        @{
            Name = '清理构建缓存 (flutter clean)'
            Command = 'flutter clean'
            FallbackCommand = $null
        }
    )
    Start-StepPipeline -Label '清理构建缓存' -Steps $Steps
})

$Controls['btnStop'].Add_Click({
    if (-not $Script:IsBuilding) { return }
    $Script:CancelRequested = $true
    $Controls['btnStop'].IsEnabled = $false
    $Controls['txtStatus'].Text = '正在停止构建进程...'
    $Runner.KillTree()
})

$Controls['btnClearLog'].Add_Click({
    $Controls['txtLog'].Clear()
})

$Window.Add_Closing({
    param($sender, $e)
    if ($Script:IsBuilding) {
        $Confirm = [System.Windows.MessageBox]::Show(
            '当前仍有构建任务在运行，确定要停止并关闭窗口吗？',
            '确认退出',
            [System.Windows.MessageBoxButton]::YesNo,
            [System.Windows.MessageBoxImage]::Warning
        )
        if ($Confirm -ne [System.Windows.MessageBoxResult]::Yes) {
            $e.Cancel = $true
            return
        }
        $Script:CancelRequested = $true
        $Timer.Stop()
        $Runner.KillTree()
    }
    $Runner.Dispose()
})

$Window.Dispatcher.Add_UnhandledException({
    param($sender, $e)
    $ErrMsg = $e.Exception.Message
    try {
        $Timer.Stop()
        if ($Script:IsBuilding) {
            $Runner.KillTree()
            Set-UiBusy -Busy $false
        }
        $Controls['txtStatus'].Text = "界面异常：$ErrMsg"
        Write-Log "[ERROR] $ErrMsg"
    } catch {
    }
    [System.Windows.MessageBox]::Show(
        "界面操作发生异常：$ErrMsg",
        'iSubscribe 构建工具',
        [System.Windows.MessageBoxButton]::OK,
        [System.Windows.MessageBoxImage]::Error
    ) | Out-Null
    $e.Handled = $true
})

if ($SelfTest) {
    [void][ISubscribeBuildRunner]
    Write-Log 'SelfTest log check'
    Set-UiBusy -Busy $true
    Set-UiBusy -Busy $false

    $FullSteps = Build-StandardSteps -Mode 'Debug' -SkipPrep $false -VerboseLog $true
    if ($FullSteps.Count -ne 4) {
        throw "Expected 4 steps in full mode, got $($FullSteps.Count)"
    }
    $FastSteps = Build-StandardSteps -Mode 'Release' -SkipPrep $true -VerboseLog $false
    if ($FastSteps.Count -ne 1) {
        throw "Expected 1 step in fast mode, got $($FastSteps.Count)"
    }

    $Runner.Start($AppDir, 'echo RUNNER_OK')
    $Deadline = [DateTime]::UtcNow.AddSeconds(3)
    while ($Runner.IsRunning -and [DateTime]::UtcNow -lt $Deadline) {
        Start-Sleep -Milliseconds 50
    }
    if ($Runner.IsRunning) {
        $Runner.KillTree()
        throw 'SelfTest runner timed out'
    }
    if ($Runner.ExitCode -ne 0) {
        throw "SelfTest runner failed with exit code $($Runner.ExitCode)"
    }
    $Out = ($Runner.DrainLines() -join "`n")
    if ($Out -notmatch 'RUNNER_OK') {
        throw "SelfTest runner output missing RUNNER_OK: $Out"
    }
    $Runner.Dispose()
    Write-Output 'SELFTEST_OK'
    exit 0
}

[void]$Window.ShowDialog()
