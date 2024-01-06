function [tbl_sub] = CamusIdentifyFrameTimestamps(tbl_sub)

tic_row = tic;
for i_row = 1:size(tbl_sub, 1)
%     tbl_sub.dts_frame{i_row} = cell(numel(tbl_sub.file_csv{i_row}), 1);
    tbl_sub.dts_frame{i_row} = [];
    tbl_sub.idx_frame_in_vid{i_row} = uint32([]);
    tbl_sub.idx_vid_for_frame{i_row} = uint16([]);

%     tic_file = tic;
    for i_file = 1:numel(tbl_sub.file_csv{i_row})
        dts_frame = CamusLoadFrameTimestampCsv(tbl_sub.file_csv{i_row}{i_file}, tbl_sub.dir_vid{i_row});
        tbl_sub.dts_frame{i_row} = [tbl_sub.dts_frame{i_row}; dts_frame];
        tbl_sub.idx_frame_in_vid{i_row} = [tbl_sub.idx_frame_in_vid{i_row}; (1:numel(dts_frame))'];
        tbl_sub.idx_vid_for_frame{i_row} = [tbl_sub.idx_vid_for_frame{i_row}; i_file * ones(numel(dts_frame), 1)];
%         TimeUpdate(i_file, numel(tbl_sub.file_csv{i_row}), 1, tic_file, 'File');
    end

    TimeUpdate(i_row, size(tbl_sub, 1), 1, tic_row, 'Row');
end
fprintf('Done identifying frame timestamps\n');
