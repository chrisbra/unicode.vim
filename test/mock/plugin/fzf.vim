" Minimal stand-in for fzf: records the spec and "selects" g:fzf_mock_select.
let g:fzf_mock_spec = {}
let g:fzf_mock_select = ''

function! fzf#wrap(spec) abort
  return a:spec
endfunction

function! fzf#run(spec) abort
  let g:fzf_mock_spec = a:spec
  let lines = filter(copy(a:spec.source), 'v:val =~# g:fzf_mock_select')
  " fzf --ansi strips the color codes from the selected lines
  call map(lines, 'substitute(v:val, "\x1b\\[[0-9;]*m", "", "g")')
  call a:spec['sink*'](lines)
endfunction
