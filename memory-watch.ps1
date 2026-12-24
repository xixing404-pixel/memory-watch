Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
$form = New-Object System.Windows.Forms.Form
$form.Text = '内存观察'
$form.ClientSize = New-Object System.Drawing.Size(680, 490)
$form.MinimumSize = New-Object System.Drawing.Size(600, 420)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)
$summary = New-Object System.Windows.Forms.Label
$summary.SetBounds(16, 16, 520, 60)
$summary.Anchor = 'Top, Left, Right'
$refresh = New-Object System.Windows.Forms.Button
$refresh.Text = '刷新快照'
$refresh.SetBounds(560, 20, 104, 32)
$refresh.Anchor = 'Top, Right'
$list = New-Object System.Windows.Forms.ListView
$list.SetBounds(16, 90, 648, 320)
$list.Anchor = 'Top, Bottom, Left, Right'
$list.View = 'Details'
$list.FullRowSelect = $true
[void]$list.Columns.Add('进程', 280)
[void]$list.Columns.Add('PID', 100)
[void]$list.Columns.Add('工作集 MiB', 160)
$status = New-Object System.Windows.Forms.Label
$status.SetBounds(16, 420, 648, 55)
$status.Anchor = 'Bottom, Left, Right'
$form.Controls.AddRange([System.Windows.Forms.Control[]]@($summary, $refresh, $list, $status))
$form.AcceptButton = $refresh
$refresh.Add_Click({
    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        $total = [double]$os.TotalVisibleMemorySize / 1MB
        $free = [double]$os.FreePhysicalMemory / 1MB
        $rows = @(Get-Process -ErrorAction Stop | ForEach-Object {
            try {
                [pscustomobject]@{Name=$_.ProcessName; Id=$_.Id;  Memory=($_.WorkingSet64 / 1MB)}
        } catch {}
    } | Sort-Object Memory -Descending | Select-Object -First 30)
    $list.BeginUpdate()
    try {
        $list.Items.Clear()
        foreach ($r in $rows) {
            $item = [System.Windows.Forms.ListViewItem]::new([string]$r.Name)
            [void]$item.SubItems.Add([string]$r.Id)
            [void]$item.SubItems.Add(('{0:N1}' -f $r.Memory))
            [void]$list.Items.Add($item)
        }
    } finally { $list.EndUpdate() }
    $summary.Text = ('物理内存：总计 {0:N2} GiB，可用 {1:N2} GiB' -f $total, $free)
    $status.Text = ('快照 {0:HH:mm:ss}；仅观察，不结束进程或释放内存。'  -f (Get-Date))
} catch {
    $status.Text = '刷新失败：' + $_.Exception.Message
}
})
$form.Add_Shown({ $refresh.PerformClick() })
[void]$form.ShowDialog()
$form.Dispose()
