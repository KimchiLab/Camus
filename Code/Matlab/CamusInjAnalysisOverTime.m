%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Set Parameters for which Sessions to Analyze
name_lightdark = {}; % For all leave empty
% name_lightdark = {'Dark', 'Light'};
% name_lightdark = {'Dark'};
% name_lightdark = {'Light'};

% name_substance = {}; % For all leave empty
% name_substance = {'Sal', 'Scop', 'LPS', 'None'};
name_substance = {'None'};
% name_substance = {'Sal', 'Scop'};

name_mouse = {}; % For all mice leave empty
% name_mouse = {'3452'};

name_sex = {}; % For all mice leave empty

name_genotype = {}; % For all mice leave empty
% name_genotype = {'WT'};

% Age limits in months [min max]
age_limit_mo = []; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [-inf inf]; % For all mice leave empty or from -inf to inf, otherwise specify as number of months, e.g. = 8
% age_limit_mo = [8 inf];

% Dose limits in mg/kg [min max]
dose_limit_mg_kg = [-inf inf]; % For all mice leave empty, otherwise specify as doses of interest by mix and max

% Time for analysis in units of hours surrounding injections, currently assuming integers below
hour_limit = [-1 72];

% Define duration for binning
dur_bin = minutes(1); % Duration of bins for saving, can always be made longer later for plotting

%% Based on above parameters, identify injections and video files
[tbl_sub, tbl_inj] = CamusIdentifyInjections(camus_dir.spreadsheet, name_substance, name_lightdark, name_mouse, name_sex, name_genotype);

%% Begin analysis of DLC data to extract usable features/data, e.g. velocity over frames/time
dur_edges = hours(0):dur_bin:hours(hour_limit(2)); % start at injection time, even if collected earlier (for now)

t_row = TimeCounter(size(tbl_sub, 1), 1, 'Camus Inj Row');
for i_row = 1:size(tbl_sub, 1)
    [tbl_file, tbl_feature] = CamusInjFeatureExtraction(camus_dir, tbl_sub(i_row, :), hour_limit);
    if numel(tbl_feature)
        % Convert to bin values (histogram) over time
        tbl_sub.dts_edges{i_row} = tbl_sub.dts_inj(i_row) + dur_edges;
        % discretize assigns each dts_frame timestamp to a position between bin edges
        loc = discretize(tbl_feature.dts_frame, tbl_sub.dts_edges{i_row});
    
        % Is there any missing timestamp bins--i.e. if timestamps do not extend the full amount of the expected edges?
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
            tbl_feature{idx_add, mask_logical} = NaN; % Only single & double support NaN, not logical or int types
            warning('on', 'MATLAB:table:RowsAddedExistingVars');
        end
    
        % Calculate and assign bin features back to main table subset
        temp_groups = findgroups(loc);
        for i_col = 1:size(tbl_feature, 2)
            bin_col_name = sprintf('bin_%s', tbl_feature.Properties.VariableNames{i_col});
            tbl_sub.(bin_col_name){i_row} = splitapply(@(x)mean(x,'omitnan'), tbl_feature{:, i_col}, temp_groups);
        end
    
        % % Plot bin data
        % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.velocity_bin{i_row})
        % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.rear_bin{i_row})
        % plot(tbl_sub.dts_edges{i_row}(2:end), tbl_sub.food_bin{i_row})
        % axis tight;
    end
    
    % Update timer
    t_row = t_row.UpdateStep;
end

% %% Save combined data w/Vel
file_save = sprintf('DbCamusInjbinFeatures-%s.mat', DateTimestamp());
dir_summary = fullfile(camus_dir.data_parent, 'Summary');
tic;
fprintf('Saving as %s in %s...\n', file_save, dir_summary);
save(fullfile(dir_summary, file_save), 'tbl_sub', '-mat', '-v7.3');
fprintf('Done %.1f sec\n', toc);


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

