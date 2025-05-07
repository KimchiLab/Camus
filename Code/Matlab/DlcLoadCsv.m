function tbl_data = DlcLoadCsv(filename)

%% Load file: Diff by Matlab years/releases
% Compatibility Considerations
% Results of detectImportOptions function used by default to import tabular data
% Auto Behavior changed in R2020a
% https://www.mathworks.com/help/matlab/ref/readtable.html

[file_dir, file_name, file_ext] = fileparts(filename);

% Check for prior matlab saved file
flag_load_prior = true;

file_mat = fullfile(file_dir, [file_name, '.mat']);
if exist(file_mat, 'file') && flag_load_prior
    try
        load(file_mat, 'tbl_data');
    catch
        fprintf('Could not load %s, possibly due to incomplete save, reprocessing\n', file_mat);
    end
end

if exist('tbl_data', 'var') && numel(tbl_data)
    return;
else

    if isempty(file_ext)
        filename = [filename '.csv'];
    end

    num_row_header = 3;
    txt_line = cell(num_row_header, 1);
    fid = fopen(filename);
    for i_row = 1:num_row_header
        txt_line{i_row} = fgetl(fid);
    end
    fclose(fid);

    str_split = regexp(txt_line, ',', 'split');
    str_split = vertcat(str_split{:});
    num_col = size(str_split, 2);
    var_names = cell(1, num_col);
    for i_col = 1:num_col
        var_names{i_col} = sprintf('%s_%s', str_split{2, i_col}, str_split{3, i_col});
    end
    % var_names{1} = 'ID'; % Just an FYI; skipping this regardless

    % Set import options
    opts = delimitedTextImportOptions('NumVariables', num_col);
    opts.VariableNames = var_names;
    opts = setvartype(opts, 1:num_col, 'double');
    opts.SelectedVariableNames = var_names(2:end); % Don't import first column
    opts.DataLines(1) = num_row_header + 1;

    tbl_data = readtable(filename, opts);

    % Above can be very slow for large csv files,
    % esp across network e.g. >200k entries = 515 seconds
    % So resave data as matlab file for future loads, save =73, load=70
    save(file_mat, 'tbl_data');

end
