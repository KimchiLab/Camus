function colors = CamusInjColors(cell_substances)

colors = cell(numel(cell_substances), 1);
for i_sub = 1:numel(cell_substances)
    switch(lower(cell_substances{i_sub}))
        case {'lps: e.coli l2630'}
            colors{i_sub} = ColorPicker('darkblue');
        case {'lps: salmonella l5886'}
            colors{i_sub} = ColorPicker('blue');
        case {'saline'}
            colors{i_sub} = ColorPicker('darkgray');
        case {'scopolamine'}
            colors{i_sub} = ColorPicker('red');
        otherwise
            colors{i_sub} = ColorPicker('black');
    end

end
