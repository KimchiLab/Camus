function [tbl_sub] = CamusIdentifyFrameTimestamps(tbl_sub)

tic_row = tic;
for i_row = 1:size(tbl_sub, 1)
    tic_file = tic;
    tbl_sub.dts_frame{i_row} = cell(numel(tbl_sub.file_csv{i_row}), 1);
    for i_file = 1:numel(tbl_sub.file_csv{i_row})
        dts_frame = CamusLoadFrameTimestampCsv(tbl_sub.file_csv{i_row}{i_file}, tbl_sub.dir_vid{i_row});
        tbl_sub.dts_frame{i_row}{i_file} = dts_frame;
        TimeUpdate(i_file, numel(tbl_sub.file_csv{i_row}), 1, tic_file);
    end
    TimeUpdate(i_row, size(tbl_sub, 1), 1, tic_row);
end
