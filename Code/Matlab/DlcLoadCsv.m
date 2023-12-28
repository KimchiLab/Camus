function tbl_data = DlcLoadCsv(filename)

%% Load file: Diff by Matlab years/releases
% Compatibility Considerations
% Results of detectImportOptions function used by default to import tabular data
% Behavior changed in R2020a
% https://www.mathworks.com/help/matlab/ref/readtable.html
% tbl_data = readtable(filename, opts, 'Format','auto');
% tbl_data = readtable(filename, opts, 'HeaderLines', 3); % Prior test
% tbl_data = readtable(filename, opts); % up until R2019b
% tbl_data = readtable(filename); % up until R2019b

[file_dir, file_name, file_ext] = fileparts(filename);
if isempty(file_ext)
    filename = [filename '.csv'];
end

[ver_matlab, date_str] = version();

if datetime(date_str) >= datetime('01/01/2020', 'InputFormat', 'MM/dd/yyyy')
    tbl_header = readtable(filename, 'Format', 'auto');
    tbl_data = readtable(filename);
    % Rename data columns
    num_cols = size(tbl_header, 2);
    var_names = cell(1, num_cols);
    for i_col = 1:num_cols
        var_names{i_col} = sprintf('%s_%s', tbl_header{1, i_col}{1}, tbl_header{2, i_col}{1});
    end
    var_names{1} = 'ID';
    tbl_data.Properties.VariableNames = var_names;
else % 2019b and earlier
    tbl_header = readtable(filename, 'ReadVariableNames', false);
    opts = detectImportOptions(filename);
    num_var = numel(opts.VariableTypes);
    opts = setvartype(opts, 2:num_var, 'double');
    tbl_data = readtable(filename, opts); % up until R2019b
    % Rename data columns
    num_cols = size(tbl_header, 2);
    var_names = cell(1, num_cols);
    for i_col = 1:num_cols
        var_names{i_col} = sprintf('%s_%s', tbl_header{2, i_col}{1}, tbl_header{3, i_col}{1});
    end
    var_names{1} = 'ID';
    tbl_data.Properties.VariableNames = var_names;
end


