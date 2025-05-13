function str_text = FormatCellString(cell_str)

str_text = '';

if numel(cell_str)
    str_text = cell_str{1};
    if numel(cell_str) > 1
        for i_cell = 2:numel(cell_str)
            str_text = sprintf('%s, %s', str_text, cell_str{i_cell});
        end
    end
end
