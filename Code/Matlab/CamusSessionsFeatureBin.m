function [tbl_bin, tbl_file] = CamusSessionsFeatureBin(camus_dir, tbl_sub, hour_limit, dur_bin, flag_load_prior)

%%% Need to limit to only requesting 1 file at a time?
if size(tbl_sub, 1) ~= 1
    fprintf('!!! Error: %s currently only supports 1 Camus merge session at a time\n', mfilename);
    return;
end

%% Begin analysis of DLC data to extract usable features/data, e.g. velocity over frames/time
dur_edges = hours(0):dur_bin:hours(hour_limit(2)); % start at session time, even if collected earlier (for now)
tbl_bin = table;
tbl_file = table;

% t_row = TimeCounter(size(tbl_sub, 1), 1, 'Camus Session Row');
for i_row = 1:size(tbl_sub, 1)
    str_substance = tbl_sub.Substance{i_row};
    str_substance = matlab.lang.makeValidName(str_substance); % remove invalid char
    % If bins are greater than 1 min, then write as min, if less, write as sec
    if dur_bin > minutes(1)
        file_merge_bin = sprintf('CamusMergeBin-%s-%s-%s-From%d-To%d-DurMin%d.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateSession(i_row), 'Format', 'yyyyMMdd'), hour_limit(1), hour_limit(2), minutes(dur_bin));
    else
        file_merge_bin = sprintf('CamusMergeBin-%s-%s-%s-From%d-To%d-DurSec%d.mat', tbl_sub.MouseID{i_row}, str_substance, datetime(tbl_sub.DateSession(i_row), 'Format', 'yyyyMMdd'), hour_limit(1), hour_limit(2), seconds(dur_bin));
    end

    % Check if feature file already exists
    if flag_load_prior
        fullfile_merge = fullfile(camus_dir.summary, file_merge_bin);
        if exist(fullfile_merge, 'file')
            load(fullfile_merge, 'tbl_file', 'tbl_bin');
            if ~exist('tbl_file', 'var') || isempty(tbl_file) || ~exist('tbl_bin', 'var') || isempty(tbl_bin)
                fprintf('No binned data in %s\n', file_merge_feature);
            else
                % %%% Check that all planned current features are present
                [~, tbl_feature] = CamusSessionsFeatureExtraction();
                name_planned_feature = strcat('bin_', tbl_feature.Properties.VariableNames);
                num_missing = sum(~ismember(name_planned_feature, tbl_bin.Properties.VariableNames));
                if 0 == num_missing
                    return;
                end
            end
        end
    end

    [tbl_file, tbl_feature] = CamusSessionsFeatureExtraction(camus_dir, tbl_sub(i_row, :), hour_limit, flag_load_prior);
    if numel(tbl_feature)
        % Convert to bin values (histogram) over time
        tbl_sub.dts_edges{i_row} = tbl_sub.dts_session(i_row) + dur_edges;
        % discretize assigns each dts_frame timestamp to a position between bin edges
        loc = discretize(tbl_feature.dts_frame, tbl_sub.dts_edges{i_row});
    
        % Are there any missing timestamp bins--i.e. if timestamps do not extend the full amount of the expected edges?
        missing_bins = setdiff(1:numel(tbl_sub.dts_edges{i_row})-1, unique(loc(~isnan(loc))));
        if numel(missing_bins)
            temp_add = numel(missing_bins);
            idx_add = numel(loc) + (1:temp_add);
            loc(idx_add) = missing_bins;
            col_class = varfun(@class,tbl_feature,'OutputFormat','cell');
            warning('off', 'MATLAB:table:RowsAddedExistingVars');
            mask_dt = strcmpi(col_class, 'datetime');
            tbl_feature{idx_add, mask_dt} = NaT;
            mask_double = strcmpi(col_class, 'double');
            tbl_feature{idx_add, mask_double} = NaN; % Only single & double support NaN, not logical or int types
            % Covnvert to double in order to include NaN
            idx_logical = find(strcmpi(col_class, 'logical'));
            for i_col = 1:numel(idx_logical)
                temp_col_name = tbl_feature.Properties.VariableNames{idx_logical(i_col)};
                tbl_feature.(temp_col_name) = double(tbl_feature.(temp_col_name));
            end
            tbl_feature{idx_add, idx_logical} = NaN; % Only single & double support NaN, not logical or int types
            warning('on', 'MATLAB:table:RowsAddedExistingVars');
        end
    
        % Calculate and assign bin features back to main table subset
        temp_groups = findgroups(loc);
        for i_col = 1:size(tbl_feature, 2)
            bin_col_name = sprintf('bin_%s', tbl_feature.Properties.VariableNames{i_col});
            tbl_bin.(bin_col_name) = splitapply(@(x)mean(x,'omitnan'), tbl_feature{:, i_col}, temp_groups);
        end
    
        % % Plot bin data
        % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.velocity_bin{i_row})
        % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.rear_bin{i_row})
        % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.food_bin{i_row})
        % axis tight;

        % Save individual sessions, process one by one to extract features in next function
        if numel(tbl_bin)
            dir_save = fullfile(camus_dir.data_parent, 'Summary');
            fprintf('Saving as %s in %s...\n', file_merge_bin, dir_save);
            tbl_file = tbl_sub(i_row, :);
            save(fullfile(dir_save, file_merge_bin), 'tbl_file', 'tbl_bin', 'hour_limit', 'dur_bin', '-mat', '-v7.3');
        end
    end
    
    % Update timer
    % t_row = t_row.UpdateStep;
end

% % %% Save combined binned data
% file_save = sprintf('DbCamusSessionBinFeatures-%s.mat', DateTimestamp());
% camus_dir.summary = fullfile(camus_dir.data_parent, 'Summary');
% tic;
% fprintf('Saving as %s in %s...\n', file_save, camus_dir.summary);
% save(fullfile(camus_dir.summary, file_save), 'tbl_sub', '-mat', '-v7.3');
% fprintf('Done %.1f sec\n', toc);


% %% Play "Movie" of frames
% idx_p = find(contains(tbl_dlc.Properties.VariableNames, 'likelihood')); % depends on removing
% p_thresh = 0.9;
% clf;
% width = 640;
% height = 360;
% hold on;
% axis equal;
% axis([0 width, 0 height]);
% set(gca, 'YDir', 'reverse');
% for i_frame = 1:30:size(tbl_dlc, 1)
%     cla; 
%     for i_col = 1:numel(idx_p)
%         if tbl_dlc{i_frame, idx_p(i_col)} > p_thresh
%             plot(tbl_dlc{i_frame, idx_p(i_col)-2}, tbl_dlc{i_frame, idx_p(i_col)-1}, '.k');
%         end
%     end
%     title(i_frame);
%     pause(0.001);
% end

