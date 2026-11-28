# 対応スクリプト一覧.md を自動生成するスクリプト

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$contentsPath = Join-Path $root "../Contents"
$outputPath = Join-Path $root "../対応スクリプト一覧.md"

$rows = @()

# Contents 以下のすべての .aul2 ファイルを処理
Get-ChildItem -Path $contentsPath -Filter "*.aul2" -File -Recurse |
    Sort-Object FullName |
    ForEach-Object {

        $author = ""
        $link = ""
        $section = $null
        $scriptName = $null
        $japaneseName = $null

        $lines = Get-Content -LiteralPath $_.FullName -Encoding UTF8

        foreach ($line in $lines) {

            # @author は次の @author が出るまで有効
            if ($line -match '^\s*;\s*@author\s+(.+?)\s*$') {
                $author = $matches[1].Trim()
                continue
            }

            # @link は次の @link が出るまで有効
            if ($line -match '^\s*;\s*@link\s+(.+?)\s*$') {
                $link = $matches[1].Trim()
                continue
            }

            # セクション開始
            if ($line -match '^\s*\[(.+?)\]\s*$') {

                # 前のセクションを確定
                if ($null -ne $section -and $null -ne $scriptName) {
                    $rows += [PSCustomObject]@{
                        Author       = $authorForSection
                        ScriptName   = $scriptName
                        JapaneseName = $japaneseName
                        Link         = $linkForSection
                    }
                }

                $section = $matches[1]
                $scriptName = $null
                $japaneseName = $null

                $authorForSection = $author
                $linkForSection = $link

                continue
            }

            # セクション内の最初の「名前=日本語名」を取得
            if ($null -ne $section -and
                $null -eq $scriptName -and
                $line -match '^\s*([^=]+?)=(.+?)\s*$') {

                $scriptName = $matches[1].Trim()
                $displayName = $matches[2].Trim()

                if ($displayName -match '^(.+?)@.+$') {
                    # @以降がスクリプト識別情報の場合
                    # → @より前だけを日本語名として使用
                    $japaneseName = $matches[1].Trim()
                }
                elseif ($displayName.EndsWith(')')) {
                    # @がない場合は、末尾の括弧の「外側のペア」だけを除去
                    # 入れ子になった括弧は維持する
                    $depth = 0
                    $openingParen = -1

                    for ($i = $displayName.Length - 1; $i -ge 0; $i--) {
                        if ($displayName[$i] -eq ')') {
                            $depth++
                        }
                        elseif ($displayName[$i] -eq '(') {
                            $depth--

                            if ($depth -eq 0) {
                                $openingParen = $i
                                break
                            }
                        }
                    }

                    if ($openingParen -gt 0) {
                        $japaneseName = $displayName.Substring(0, $openingParen).Trim()
                    }
                    else {
                        $japaneseName = $displayName
                    }
                }
                else {
                    $japaneseName = $displayName
                }
            }
        }

        # ファイル末尾のセクションを確定
        if ($null -ne $section -and $null -ne $scriptName) {
            $rows += [PSCustomObject]@{
                Author       = $authorForSection
                ScriptName   = $scriptName
                JapaneseName = $japaneseName
                Link         = $linkForSection
            }
        }
    }

# Markdown を生成
$markdown = @(
    "# 対応スクリプト / フィルタプラグイン"
    "スクリプト名をクリックすると各配布ページにアクセスできます。(作者名は敬称略)"
    ""
    "| 作者 | スクリプト名 | 日本語名 |"
    "|---|---|---|"
)

foreach ($row in $rows) {

    $author = $row.Author
    $scriptName = $row.ScriptName
    $japaneseName = $row.JapaneseName
    $link = $row.Link

    if ([string]::IsNullOrWhiteSpace($link)) {
        $scriptCell = $scriptName
    }
    else {
        $scriptCell = "[$scriptName]($link)"
    }

    $markdown += "| $author | $scriptCell | $japaneseName |"
}

# UTF-8 で出力
[System.IO.File]::WriteAllLines(
    $outputPath,
    $markdown,
    [System.Text.UTF8Encoding]::new($false)
)

Write-Host "対応スクリプト一覧.md を生成しました。"
Write-Host "登録件数: $($rows.Count)"