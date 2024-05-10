 function [tbl_sub] = CamusIdentifyFrameTimestamps(tbl_sub)

% t_row = TimeCounter(size(tbl_sub, 1), 1, 'Frame timestamp rows');
% fprintf('Identifying frame timestamps...\n');
for i_row = 1:size(tbl_sub, 1)
%     tbl_sub.dts_frame{i_row} = cell(numel(tbl_sub.file_csv{i_row}), 1);
    tbl_sub.dts_frame{i_row} = [];
    tbl_sub.idx_frame_in_vid{i_row} = uint32([]);
    tbl_sub.idx_vid_for_frame{i_row} = uint16([]);

    % t_file = TimeCounter(numel(tbl_sub.file_csv{i_row}), 1, 'Frame timestamp files');
    for i_file = 1:numel(tbl_sub.file_csv{i_row})
        dts_frame = CamusLoadFrameTimestampCsv(tbl_sub.file_csv{i_row}{i_file}, tbl_sub.dir_vid{i_row});
        if ~isdatetime(dts_frame)
            error('!!! Error: File %s does not have valid dates and times. This is likely due to a file error.\n!!! Please check and repair the original file if possible in %s\n' ...
                  , tbl_sub.file_csv{i_row}{i_file}, tbl_sub.dir_vid{i_row});
        end
        tbl_sub.dts_frame{i_row} = [tbl_sub.dts_frame{i_row}; dts_frame];
        tbl_sub.idx_frame_in_vid{i_row} = [tbl_sub.idx_frame_in_vid{i_row}; (1:numel(dts_frame))'];
        tbl_sub.idx_vid_for_frame{i_row} = [tbl_sub.idx_vid_for_frame{i_row}; i_file * ones(numel(dts_frame), 1)];
        % t_file = t_file.UpdateStep;
    end

    % t_row = t_row.UpdateStep;
end
% fprintf('Done identifying frame timestamps\n');

