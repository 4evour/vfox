<#
 Copyright 2026 Han Li and contributors

 Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
 You may obtain a copy of the License at

     http://www.apache.org/licenses/LICENSE-2.0

 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and
 limitations under the License.
#>

# A native completer gets the word, the command line and the cursor, in that
# order. $wordToComplete is the word being completed, $commandAst the command
# line, and $cursorPosition where in it the cursor is: only the text before the
# cursor is completed and runs again with the completion flag.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingInvokeExpression', '')]
param()

Register-ArgumentCompleter -Native -CommandName vfox -ScriptBlock {
    param($wordToComplete, $commandAst, $cursorPosition)
    $prefix = $wordToComplete -replace '["'']', ''
    $line = $commandAst.Extent.Text
    $before = $cursorPosition - $commandAst.Extent.StartOffset
    if ($before -ge 0 -and $before -lt $line.Length) {
        $line = $line.Substring(0, $before)
    }
    if ($wordToComplete -match '^["'']') {
        $tokens = $null
        $errors = $null
        $null = [System.Management.Automation.Language.Parser]::ParseInput($line, [ref]$tokens, [ref]$errors)
        if (@($errors | Where-Object { $_.ErrorId -eq 'TerminatorExpectedAtEndOfString' }).Count -gt 0) {
            # The quote around the word is still open: PowerShell adds its
            # closing quote to $wordToComplete, but not to the line, so finish
            # the line before running it again.
            $line += $wordToComplete.Substring(0, 1)
        }
    }
    $other = "$line --generate-shell-completion"
    # vfox switches to the zsh candidate format when SHELL ends with zsh, so
    # ask for the plain format while the line runs, like the other scripts do.
    $shell = $env:SHELL
    $env:SHELL = 'powershell'
    try {
        Invoke-Expression $other | Where-Object {
            $_.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)
        } | ForEach-Object {
            [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
        }
    }
    finally {
        $env:SHELL = $shell
    }
}
