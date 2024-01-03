%% Load Camus frame timestamp csv
function [dts_frame] = CamusLoadFrameTimestampCsv(filename_csv, file_dir)

% Check for prior matlab saved file
[~, file_name, file_ext] = fileparts(filename_csv);
file_mat = fullfile(file_dir, [file_name, '-csv.mat']);
if exist(file_mat, 'file')
    load(file_mat, 'dts_frame');
else
    % Import option for datetimestamp csv files: 2 column file, only need 2nd
    dts_opts = delimitedTextImportOptions;
    dts_opts.VariableNames = {'Index', 'Timestamp'};
    dts_opts.VariableTypes = {'double', 'datetime'};
    % dts_opts.SelectedVariableNames = {'Timestamp'}; % Don't import first column
    dts_opts = setvaropts(dts_opts, 2, 'InputFormat', 'yyyyMMdd-HHmmss.SSSSSS');
    
    if isempty(file_ext)
        filename_csv = [filename_csv '.csv'];
    end
    
    if exist('file_dir', 'var')
        file_ts_csv = fullfile(file_dir, filename_csv);
    else
        file_ts_csv = filename_csv;
    end
    
    tbl_dts_frame = readtable(file_ts_csv, dts_opts);

    % Early files had bug where timestamps would be recorded even for missing frames, fixed on 2024/01/02
    if sum(diff(tbl_dts_frame.Index) == 0)
        % Throw out first "frame"
        idx = find(diff(tbl_dts_frame.Index) == 0);
        tbl_dts_frame(idx, :) = [];
    end

    dts_frame = tbl_dts_frame.Timestamp;
    
    % Save as Matlab file too
    save(file_mat, 'dts_frame');
end
