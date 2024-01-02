%% Load Camus frame timestamp csv
function dts_frame = CamusLoadFrameTimestampCsv(filename_csv, file_dir)

% Import option for datetimestamp csv files: 2 column file, only need 2nd
dts_opts = delimitedTextImportOptions;
dts_opts.VariableNames = {'Index', 'Timestamp'};
dts_opts.VariableTypes = {'double', 'datetime'};
dts_opts.SelectedVariableNames = {'Timestamp'}; % Don't import first column
dts_opts = setvaropts(dts_opts, 2, 'InputFormat', 'yyyyMMdd-HHmmss.SSSSSS');

[~, ~, file_ext] = fileparts(filename_csv);
if isempty(file_ext)
    filename_csv = [filename_csv '.csv'];
end

if exist('file_dir', 'var')
    file_ts_csv = fullfile(file_dir, filename_csv);
else
    file_ts_csv = filename_csv;
end

tbl_dts_frame = readtable(file_ts_csv, dts_opts);
dts_frame = tbl_dts_frame.Timestamp;
