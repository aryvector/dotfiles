-- {{name}}, {{look}}. Made by aryshell from theme.json: change it there. apps/nvim/lua/ary/colours.lua paints with it.
return {
  look = '{{look}}', round = {{radius}} > 0, lean = {{lean}} > 0, chosen = '{{chosen}}', tabLine = '{{tabFoot}}' == '{{accText}}' and 'bottom' or 'top',
  fg = '{{fg}}', bg = '{{bg}}', accText = '{{accText}}', muted = '{{muted}}', soft = '{{soft}}', line = '{{line}}', edge = '{{edge}}', card = '{{card}}', ghost = '{{ghost}}',
  slab = '{{slab}}', onSlab = '{{onSlab}}', head = '{{head}}', onHead = '{{onHead}}', side = '{{side}}', tab = '{{tabGround}}', onTab = '{{onTab}}', bar = '{{bar}}', onBar = '{{onBar}}',
  red = '{{red}}', amber = '{{amber}}', blue = '{{c4}}', green = '{{c2}}',
  selection = '{{accText|mix bg 72}}', same = '{{accText|mix bg 84}}', found = '{{amber|mix bg 70}}', added = '{{accText|mix bg 86}}', removed = '{{red|mix bg 82}}',
  keyword = { '{{keywordColour}}', '{{keywordStyle}}' }, string = { '{{stringColour}}', '{{stringStyle}}' }, number = { '{{numberColour}}', '{{numberStyle}}' },
  comment = { '{{commentColour}}', '{{commentStyle}}' }, func = { '{{functionColour}}', '{{functionStyle}}' }, type = { '{{typeColour}}', '{{typeStyle}}' },
}
