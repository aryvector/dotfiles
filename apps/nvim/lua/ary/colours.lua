-- The colours of the theme, from <data>/aryshell/current/nvim.lua, which tools/render.py fills. An open window follows: the
-- folder is watched, and `current` in it leads somewhere else when the theme or the look changes.
local M = {}
local data = (vim.env.XDG_DATA_HOME or vim.env.HOME .. '/.local/share') .. '/aryshell'

local function soft(colour, ground)      -- a third of the colour over the ground
  local out = '#'
  for i = 2, 6, 2 do out = out .. ('%02x'):format(math.floor((tonumber(colour:sub(i, i + 1), 16) + 2 * tonumber(ground:sub(i, i + 1), 16)) / 3)) end
  return out
end
local function groups(c)
  local function token(t, more) return vim.tbl_extend('force', { fg = t[1], bold = t[2]:find 'bold' ~= nil, italic = t[2]:find 'italic' ~= nil }, more or {}) end
  local plain = { fg = c.fg }
  local lit = { fg = c.onSlab, bg = c.slab }
  -- Where a chosen line is a soft ground with a bar before it, its words keep the colour of the text.
  local row = c.chosen == 'bar' and { fg = c.fg, bg = c.ghost, bold = true } or { fg = c.onSlab, bg = c.slab, bold = c.chosen == 'lean' }
  return {
    Normal = { fg = c.fg, bg = c.bg }, NormalFloat = { fg = c.fg, bg = c.card }, FloatBorder = { fg = c.edge, bg = c.card }, FloatTitle = { fg = c.accText, bg = c.card, bold = true },
    Cursor = { fg = c.bg, bg = c.accText }, TermCursor = { fg = c.bg, bg = c.accText }, MCursor = { fg = c.bg, bg = c.accText },
    CursorLine = { bg = c.card }, CursorLineNr = { fg = c.accText, bg = c.card, bold = true }, CursorLineSign = { bg = c.card }, LineNr = { fg = c.muted }, SignColumn = {}, FoldColumn = { fg = c.muted }, Folded = { fg = c.muted, bg = c.card },
    Visual = { bg = c.selection }, Search = { fg = c.fg, bg = c.found }, CurSearch = { fg = c.bg, bg = c.amber }, IncSearch = { fg = c.bg, bg = c.amber }, MatchParen = { bg = c.line, bold = true }, SnippetTabstop = { bg = c.same },
    WinSeparator = { fg = c.line, bg = c.bg }, NonText = { fg = c.line }, Whitespace = { fg = c.line }, SpecialKey = { fg = c.line }, EndOfBuffer = { fg = c.bg }, Directory = { fg = c.accText }, Title = { fg = c.accText, bold = true },
    StatusLine = { fg = c.onBar, bg = c.bar }, StatusLineNC = { fg = c.onBar, bg = c.bar }, WinBar = { fg = c.muted, bg = c.side }, WinBarNC = { fg = c.muted, bg = c.side },
    Pmenu = { fg = c.fg, bg = c.card }, PmenuSel = vim.tbl_extend('force', lit, { bold = c.chosen == 'lean' }), PmenuMatch = { fg = c.accText, bold = true }, PmenuMatchSel = { fg = c.onSlab, bold = true, underline = true }, PmenuKind = { fg = c.muted }, PmenuKindSel = lit, PmenuExtra = { fg = c.muted }, PmenuExtraSel = lit, PmenuSbar = { bg = c.card }, PmenuThumb = { bg = c.muted }, PmenuBorder = { fg = c.edge, bg = c.card },
    ErrorMsg = { fg = c.red }, WarningMsg = { fg = c.amber }, MoreMsg = { fg = c.accText }, Question = { fg = c.accText }, ModeMsg = plain, MsgArea = plain,
    DiagnosticError = { fg = c.red }, DiagnosticWarn = { fg = c.amber }, DiagnosticInfo = { fg = c.blue }, DiagnosticHint = { fg = c.muted }, DiagnosticUnnecessary = { fg = c.muted },
    DiagnosticUnderlineError = { undercurl = true, sp = c.red }, DiagnosticUnderlineWarn = { undercurl = true, sp = c.amber }, DiagnosticUnderlineInfo = { undercurl = true, sp = c.blue }, DiagnosticUnderlineHint = { underdotted = true, sp = c.muted },
    LspReferenceText = { bg = c.same }, LspReferenceRead = { bg = c.same }, LspReferenceWrite = { bg = c.same }, LspReferenceTarget = {}, LspSignatureActiveParameter = { fg = c.accText, bold = true, underline = true }, LspInlayHint = { fg = c.muted },
    DiffAdd = { bg = c.added }, DiffChange = { bg = c.card }, DiffDelete = { bg = c.removed }, DiffText = { bg = c.found }, Added = { fg = c.green }, Changed = { fg = c.amber }, Removed = { fg = c.red },
    GitSignsAdd = { fg = c.green }, GitSignsChange = { fg = c.amber }, GitSignsDelete = { fg = c.red }, GitSignsAddPreview = { bg = c.added }, GitSignsDeletePreview = { bg = c.removed },

    Comment = token(c.comment), String = token(c.string), Character = token(c.string), Number = token(c.number), Float = token(c.number), Boolean = token(c.keyword), Constant = token(c.number), Identifier = plain, Function = token(c.func),
    Statement = token(c.keyword), Keyword = token(c.keyword), Operator = plain, PreProc = token(c.keyword), Type = token(c.type), StorageClass = token(c.keyword), Structure = token(c.keyword), Typedef = token(c.keyword), Special = token(c.number), Delimiter = plain, Tag = token(c.keyword), Underlined = { fg = c.accText, underline = true }, Error = { fg = c.red }, Todo = { fg = c.amber, bold = true },
    ['@variable'] = plain, ['@variable.builtin'] = token(c.keyword), ['@variable.member'] = plain, ['@property'] = plain, ['@property.json'] = token(c.keyword), ['@property.css'] = token(c.type), ['@constant'] = token(c.number), ['@constant.builtin'] = token(c.keyword), ['@module'] = plain, ['@label'] = token(c.type),
    ['@constructor'] = token(c.func), ['@constructor.lua'] = plain, ['@attribute'] = token(c.type), ['@tag'] = token(c.keyword), ['@tag.attribute'] = token(c.type), ['@tag.delimiter'] = plain, ['@punctuation'] = plain, ['@punctuation.special'] = plain, ['@keyword.operator'] = token(c.keyword), ['@string.documentation'] = token(c.comment), ['@string.escape'] = token(c.number), ['@string.special.url'] = { fg = c.accText, underline = true },
    ['@function.builtin'] = token(c.func), ['@type.builtin'] = token(c.type), ['@markup.heading'] = token(c.keyword, { bold = true }), ['@markup.strong'] = { bold = true }, ['@markup.italic'] = { italic = true }, ['@markup.strikethrough'] = { strikethrough = true }, ['@markup.link'] = { fg = c.accText }, ['@markup.link.url'] = { fg = c.accText, underline = true }, ['@markup.raw'] = token(c.string), ['@markup.list'] = token(c.keyword), ['@markup.quote'] = token(c.comment), ['@diff.plus'] = { fg = c.green }, ['@diff.minus'] = { fg = c.red },

    -- what is ours
    AryTab = { fg = c.muted, bg = c.side }, AryTabOpen = { fg = c.onTab, bg = c.tab, bold = c.chosen == 'lean', underline = c.tabLine == 'bottom', sp = c.accText }, AryTabMark = { fg = c.accText, bg = c.tab }, AryTabEdge = { fg = c.tab, bg = c.side }, AryTabLine = { fg = c.line, bg = c.side }, AryBar = { fg = c.muted, bg = c.side }, AryBarOn = { fg = c.accText, bg = c.side },
    ArySide = { fg = c.fg, bg = c.side }, ArySideHead = { fg = c.accText, bg = c.side, bold = true }, ArySideLine = { fg = c.line, bg = c.side }, ArySideMuted = { fg = c.muted, bg = c.side },
    AryRow = row, AryRowSide = { fg = c.chosen == 'bar' and c.accText or row.bg, bg = c.side }, AryRowCard = { fg = c.chosen == 'bar' and c.accText or row.bg, bg = c.card }, AryRowBar = { fg = c.accText, bg = row.bg },
    AryMatch = { fg = c.accText, bold = true }, AryMatchRow = { fg = row.fg, bold = true, underline = true }, AryMuted = { fg = c.muted }, AryOld = { fg = c.red, strikethrough = true }, AryNew = { fg = c.green }, AryStop = { bg = c.found }, AryName = { fg = c.accText }, AryLineCard = { fg = c.line }, AryMutedRow = { fg = row.fg },
    AryField = { fg = c.fg, bg = c.bg }, AryFieldEdge = { fg = c.accText, bg = c.card }, AryButton = { fg = c.fg, bg = c.bg }, AryButtonOn = lit,
    AryChip = lit, AryChipEdge = { fg = c.slab, bg = c.bar }, AryBad = { fg = c.red }, AryHint = { fg = c.muted }, AryHintKey = { fg = c.fg, bg = c.card },
    AryPanel = { fg = c.fg, bg = c.bg, bold = true }, AryPanelOff = { fg = c.muted, bg = c.bg },

    AryStep1 = { fg = soft(c.amber, c.bg) }, AryStep2 = { fg = soft(c.green, c.bg) }, AryStep3 = { fg = soft(c.type[1], c.bg) }, AryStep4 = { fg = soft(c.blue, c.bg) },
    AryTodo = { fg = c.bg, bg = c.amber, bold = true }, AryFixme = { fg = c.bg, bg = c.red, bold = true }, AryNote = { fg = c.bg, bg = c.blue, bold = true },
    SpellBad = { undercurl = true, sp = c.blue }, SpellCap = {}, SpellRare = {}, SpellLocal = {},

    NvimTreeNormal = { fg = c.fg, bg = c.side }, NvimTreeCursorLine = row, NvimTreeWinSeparator = { fg = c.line, bg = c.side }, NvimTreeEndOfBuffer = { fg = c.side }, NvimTreeFolderName = { fg = c.fg }, NvimTreeOpenedFolderName = { fg = c.fg }, NvimTreeEmptyFolderName = { fg = c.fg }, NvimTreeSymlinkFolderName = { fg = c.fg }, NvimTreeRootFolder = { fg = c.accText, bold = true }, NvimTreeFolderArrowClosed = { fg = c.muted }, NvimTreeFolderArrowOpen = { fg = c.muted }, NvimTreeIndentMarker = { fg = c.line }, NvimTreeSpecialFile = plain, NvimTreeExecFile = plain, NvimTreeImageFile = plain, NvimTreeSymlink = plain,
    NvimTreeGitFileNewHL = { fg = c.green }, NvimTreeGitFolderNewHL = { fg = c.green }, NvimTreeGitFileDirtyHL = { fg = c.amber }, NvimTreeGitFolderDirtyHL = { fg = c.amber }, NvimTreeGitFileStagedHL = { fg = c.amber }, NvimTreeGitFolderStagedHL = { fg = c.amber }, NvimTreeGitFileDeletedHL = { fg = c.red }, NvimTreeGitFolderDeletedHL = { fg = c.red }, NvimTreeGitFileRenamedHL = { fg = c.green }, NvimTreeGitFolderRenamedHL = { fg = c.green }, NvimTreeGitFileMergeHL = { fg = c.red }, NvimTreeGitFolderMergeHL = { fg = c.red }, NvimTreeGitFileIgnoredHL = { fg = c.muted }, NvimTreeGitFolderIgnoredHL = { fg = c.muted },
    NvimTreeCutHL = { fg = c.muted, italic = true }, NvimTreeCopiedHL = { fg = c.accText },
  }
end

-- Without a theme (aryshell apps off) Neovim's own colours, and ours made of them.
local function fallback()
  local get = function(name, part) local h = vim.api.nvim_get_hl(0, { name = name, link = false })[part]; return h and ('#%06x'):format(h) end
  local fg, bg, card, muted = get('Normal', 'fg'), get('Normal', 'bg'), get('CursorLine', 'bg'), get('Comment', 'fg')
  local acc, side = get('Function', 'fg'), get('NormalFloat', 'bg')
  local t = function(name) return { get(name, 'fg') or fg, '' } end
  return { look = vim.o.background, chosen = 'fill', tabLine = 'top', fg = fg, bg = bg, accText = acc, muted = muted, soft = muted, line = get('Visual', 'bg'), edge = muted, card = card, ghost = get('Visual', 'bg'), slab = get('Visual', 'bg'), onSlab = fg, head = card, onHead = fg, side = side, tab = bg, onTab = fg, bar = side, onBar = fg,
    red = get('DiagnosticError', 'fg'), amber = get('DiagnosticWarn', 'fg'), blue = get('DiagnosticInfo', 'fg'), green = get('Added', 'fg'), selection = get('Visual', 'bg'), same = card, found = get('Visual', 'bg'), added = get('DiffAdd', 'bg'), removed = card,
    keyword = { fg, 'bold' }, string = t 'String', number = t 'Constant', comment = t 'Comment', func = t 'Function', type = t 'Type' }
end

function M.paint()
  local file = loadfile(data .. '/current/nvim.lua')
  local ok, c = pcall(file or error)
  vim.o.background = ok and c.look or 'dark'
  vim.cmd 'highlight clear'
  M.now = ok and c or fallback()
  for name, value in pairs(groups(M.now)) do vim.api.nvim_set_hl(0, name, value) end
  vim.api.nvim_exec_autocmds('User', { pattern = 'AryColours' })
  vim.cmd 'redraw!'
  M.margin()
end

-- What is left of the window under the last line has the ground of the terminal, which can be dark beside a light editor.
function M.margin()
  if vim.env.KITTY_WINDOW_ID and #vim.api.nvim_list_uis() > 0 then vim.api.nvim_ui_send('\27]11;' .. M.now.bg .. '\7') end
end

function M.setup()
  M.paint()
  vim.api.nvim_create_autocmd('UIEnter', { callback = M.margin })
  vim.api.nvim_create_autocmd('VimLeavePre', { callback = function() if vim.env.KITTY_WINDOW_ID then vim.api.nvim_ui_send '\27]111\7' end end })
  local watch, wait = vim.uv.new_fs_event(), vim.uv.new_timer()
  -- `current` is put in place as a link with a new name: a moment later everything it leads to is there.
  watch:start(data, {}, function(_, name) if name == 'current' then wait:start(30, 0, vim.schedule_wrap(M.paint)); vim.defer_fn(M.margin, 1000) end end)   -- kitty reads its colours again meanwhile
end

return M
