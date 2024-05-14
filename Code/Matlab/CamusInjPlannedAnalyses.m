%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Load appropriate merged database file
file_log = 'CamusInjDbBinFeaturesLog.csv';
fullfile_log = fullfile(camus_dir.summary, file_log);
if exist(fullfile_log, 'file')
    opts = detectImportOptions(fullfile_log);
    opts.VariableTypes = repmat({'char'}, 1, size(opts.VariableTypes, 2));
    tbl_log = readtable(fullfile_log, opts);
end

% Choose which file to load
% filename_load = tbl_log.Filename{end}; % Loads last merged file
filename_load = 'CamusInjDbBinFeatures-20240513-065124.mat'; % Specify file

fprintf('Loading %s from %s ...\n', filename_load, camus_dir.summary);
load(fullfile(camus_dir.summary, filename_load));

% Restrict table to valid data: remove empty/invalid rows
mask_valid = cellfun(@numel, tbl_sub.bin_dts_frame) > 0;
tbl_sub = tbl_sub(mask_valid, :);

% Add Age categories
tbl_sub.AgeRound = round(tbl_sub.Age_moEst_);
[cat_count, cat_edge, cat_temp] = histcounts(tbl_sub.Age_moEst_, [0, 5, 8, 24]);
for i_cat = 1:numel(cat_count)
    tbl_sub.AgeCat(cat_temp == i_cat) = {sprintf('%d-%dmo', cat_edge(i_cat), cat_edge(i_cat+1))};
end

% Save copy of original table
tbl_orig = tbl_sub;

%% Load and Parse planned analyses
file_plan_xls = 'PlannedCamusAnalyses.xlsx';
tbl_plan = readtable(fullfile(camus_dir.analysis, file_plan_xls));

%% Go through each planned analysis
for i_plan = 1:size(tbl_plan, 1)
% for i_plan = 1
    % Restrict sessions
    str_restrict_criteria = tbl_plan.RestrictCriteria{i_plan};
    idx_equal = find(str_restrict_criteria == '=');
    idx_semicolon = find(str_restrict_criteria == ';');
    if numel(idx_semicolon) < numel(idx_equal)
        idx_semicolon(end+1) = numel(str_restrict_criteria) + 1;
    end
    idx_semicolon = [0, idx_semicolon];

    mask = true(size(tbl_orig, 1), 1);
    fprintf('\nPre-restrict: %d sessions\n', sum(mask));
    for i_crit = 1:numel(idx_equal)
        restrict_field = str_restrict_criteria(idx_semicolon(i_crit)+1 : idx_equal(i_crit)-1);
        % idx_comma = 
        % restrict_value 
        restrict_value = str_restrict_criteria(idx_equal(i_crit)+1 : idx_semicolon(i_crit+1)-1);
        mask_restrict = startsWith(tbl_orig.(restrict_field), restrict_value);
        mask = mask & mask_restrict;
        fprintf('Restrict Field=%s, Value(s)=%s: %d sessions\n', restrict_field, restrict_value, sum(mask_restrict));
    end
    fprintf('Post-restrict: %d sessions\n', sum(mask));

    % Parse fields to analyze
    str_analyze = tbl_plan.AnalyzeField{i_plan};
    idx_comma = find(str_restrict_criteria == ',');
    if numel(idx_comma) && idx_comma(end) < numel(str_analyze)
        idx_comma(end+1) = numel(str_analyze)+1;
    end
    idx_comma = [0, idx_comma];
    for i_field = 1:numel(idx_comma)-2
        field_analyze{i_field} = str_analyze(idx_comma(i_field)+1:idx_comma(i_field+1)-1);
    end
    fprintf('Field Analyze: %s\n', field_analyze{:});

    % Plot/Analyze restricted sessions
    

end





%% Crop to certain sessions without having to reload
tbl_sub = tbl_orig;
mask_keep = true(size(tbl_sub, 1), 1);
% mask_keep = mask_keep & startsWith(tbl_sub.LightDark, 'Light');
mask_keep = mask_keep & startsWith(tbl_sub.LightDark, 'Dark');
mask_keep = mask_keep & startsWith(tbl_sub.Substance, 'LPS');
tbl_sub = tbl_sub(mask_keep, :);




%% Define various groups & plot settings
% Define basic plot settings
plotset = struct();

% Define plotting groups: The plots will be split by the various values in this field
% plotset.groups = '';
% plotset.colors = {ColorPicker('darkblue')};
% plotset.groups = tbl_sub.Substance;
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('medgray'); ColorPicker('red')};
% plotset.colors = {ColorPicker('medgray'); ColorPicker('red')};
% plotset.groups = tbl_sub.Genotype;
% plotset.colors = {ColorPicker('red'); ColorPicker('gray')};
% plotset.groups = tbl_sub.Sex;
% plotset.colors = {ColorPicker('red'); ColorPicker('blue')};
% plotset.groups = tbl_sub.Age_moEst_ >= 8; % Separate out mice by age
% plotset.colors = {ColorPicker('red'); ColorPicker('blue')};
% plotset.groups = tbl_sub.LightDark;
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('medgray'); ColorPicker('red')};
plotset.groups = tbl_sub.Dose_mg_kg_;
plotset.colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('medgray'); ColorPicker('red')};

% % Define joint plotting groups based on more than one table column
% plotset.groups = tbl_sub(:, {'LightDark', 'Substance'});
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('red'); ColorPicker('blue'); ColorPicker('orange')};
% plotset.groups = tbl_sub(:, {'LightDark', 'Sex'});
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('red'); ColorPicker('blue'); ColorPicker('orange')};
% plotset.groups = tbl_sub(:, {'Genotype', 'Sex'});
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('red'); ColorPicker('orange')};

% Define mask of what to plot: Only values meeting the criteria will be plotted,
plotset.mask_data = true(size(tbl_sub, 1), 1);
% plotset.mask_data = startsWith(tbl_sub.Substance, 'LPS');
% str_mask = 'LPS';
% plotset.mask_data = startsWith(tbl_sub.Substance, 'Scop');
% str_mask = 'Scop';
% plotset.mask_data = startsWith(tbl_sub.Substance, 'Sal');
% str_mask = 'Sal';
% plotset.mask_data = startsWith(tbl_sub.LightDark, 'Dark');
% str_mask = 'Dark';
% plotset.mask_data = startsWith(tbl_sub.LightDark, 'Light');
% str_mask = 'Light';

% Example to mask by age, and only plot older mice
% plotset.mask_data = tbl_sub.Age_moEst_ >= 8;
% str_mask = 'OlderMice';

% Example to mask by dose, and only plot specific dose
% plotset.mask_data = tbl_sub.Dose_mg_kg_ == 0.5;
% str_mask = 'Dose0.5';

% sex = 'M';
% plotset.mask_data = plotset.mask_data & strcmpi(tbl_sub.Sex, sex); % plot only female mice
% str_mask = sprintf('%s: Sex=%c', str_mask, sex);

% plotset.mask_data = strcmpi(tbl_sub.Genotype, '5xFAD'); % plot only 5xFAD mice
% str_mask = 'Genotype=5xFAD';
% plotset.mask_data = strcmpi(tbl_sub.Sex, 'F'); % plot only female mice
% str_mask = 'Sex=F';


% General/Other plot settings
plotset.flag_legend = true;
plotset.x_lim = [hours(0) hours(hour_limit(2))];
% plotset.plot_var = false;
plotset.plot_var = true;
plotset.font_size = 8;
plotset.text_raster_fontsize = 8;
plotset.line_width = 0.5;
% plotset.boundaries = [0.7 0.9 0.75 0.9];
plotset.boundaries = [0.1 0.9 0.1 0.9];
plotset.margins = [0.05 0.05 0.05];
plotset.frac_raster_vert = 0.4;
plotset.c_lim_percentile = 5; % Percentile for color limits
% plotset.plot_individual = true;
% plotset.smooth_win = 30;


%% Prep/reformat data
% Reformat bins if needed
% dur_bin_new = minutes(1); % To rebin
dur_bin_new = minutes(10); % To rebin
% dur_bin_new = minutes(30); % To rebin
% dur_bin_new = hours(1); % To rebin
% dur_bin_new = hours(2); % To rebin
% dur_bin_new = hours(4); % To rebin

% % Calculate mean datetimestamp edge
dts_bin_center = tbl_sub.bin_dts_frame;
dts_bin_center = vertcat(dts_bin_center{:});
dts_bin_center.Format = 'h:mm a';
% Go with mode rather than mean to acount for day and night/dark and light sessions 
all_dts_start = dts_bin_center(:, 1);
temp_bin_dur = minutes(10);
bin_edges = duration(days(0):temp_bin_dur:days(1));
% hist_start = histogram(timeofday(all_dts_start), bin_edges);
[hist_val, hist_edges] = histcounts(timeofday(all_dts_start), bin_edges);
[val_max, idx_max] = max(hist_val);
mean_dts_start = hist_edges(idx_max) + temp_bin_dur/2;
mean_dts_start.Format = 'hh:mm:ss';
% mean_dts_start = mean(timeofday(dts_bin_center(:, 1)), 'omitnan');
% mean_dts_start = mean(timeofday(dts_bin_center(:, 1)), 'omitnan');
% mean_dts_center = mean(dts_bin_center, 1, 'omitnan');
% mean_dts_center = mean_dts_center - mean_dts_center(1);
% mean_dts_center = mean_dts_center + mean(timeofday(dts_bin_center(:, 1)), 'omitnan');

% Define old bin centers
dur_bin_old = dur_bin;
dur_center_old = hours(0) + dur_bin/2:dur_bin_old:hours(hour_limit(2));
mean_dts_center = dur_center_old + mean_dts_start;

% Convert to new edge
dur_edge_new = hours(0):dur_bin_new:hours(hour_limit(2));
dts_edge_new = mean_dts_start + dur_edge_new;
% loc_new = discretize(dur_center_old, dts_edge_new);
loc_new = discretize(dur_center_old, dur_edge_new);
if numel(unique(loc_new(~isnan(loc_new)))) < numel(dur_edge_new)-1
    missing_bins = setdiff(1:numel(dur_edge_new)-1, unique(loc_new(~isnan(loc_new))));
    temp_add = numel(missing_bins);
    loc_new(end + (1:temp_add)) = missing_bins;
    temp_data(:, end + (1:temp_add)) = NaN; 
end

% Come up with consensus x coordinates
x_coords = dts_edge_new(2:end);
% x_coords.Format = 'HH:mm';
x_coords = (x_coords - x_coords(1)) + median(diff(x_coords))/2;

%% Plot (grouped) data
mask_bin_data = startsWith(tbl_sub.Properties.VariableNames, 'bin_');
col_bin_data = tbl_sub.Properties.VariableNames(mask_bin_data);
col_bin_data = col_bin_data(~contains(col_bin_data, 'bin_dts_frame'));

for i_col_bin_data = 1:numel(col_bin_data)
    % Extract data into matrix form
    col_data = col_bin_data{i_col_bin_data};
    name_data = col_data(numel('bin_')+1:end);
    plotset.label_y_peth = sprintf('%s (au)', name_data);
    temp_data = tbl_sub.(col_data);
    temp_data = vertcat(temp_data{:});
    
    % Reassign temp_data to new data matrix
    data = nan(size(temp_data, 1), max(loc_new));
    for i_data = 1:size(temp_data, 1)
        data(i_data, :) = splitapply(@(x)mean(x,'omitnan'), temp_data(i_data, :), findgroups(loc_new)); % splitapply can only return an array at most?
    end
    
    % Plot data
    figure('Windowstyle', 'docked');
    [grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset);
    
    % Plot Title
    str_title = filename_load;
    if exist('str_mask', 'var') && numel(str_mask)
        str_title = sprintf('%s: %s', str_title, str_mask);
    end
    str_title = sprintf('%s: %s', str_title, name_data);
    title(grid_raster, str_title);
    
    % X Axis: Ticks & label
    xlabel(grid_peth, 'Time since injection (h:mm)') 
    grid_peth.XAxis.TickLabelFormat = 'hh:mm';
    set(grid_raster, 'TickDir','out');
    try
        grid_raster.XAxis.TickLabelFormat = 'hh:mm';
    catch
        fprintf('Warning: Unable to switch x axis to duration format\n');
        set(grid_raster, 'XTick', hours(get(grid_peth, 'XTick')));
    end
    grid_raster.XTickLabel = '';
    
    % Y axis adjustment
    grid_peth.YLim = [-inf inf];
    
    % Plot dark gray patches where lights are off
    hours_lightsoff = [9 21];
    mask_lightsoff = [0; hours_lightsoff(1) <= mod(hours(mean_dts_center(:)), 24) & mod(hours(mean_dts_center(:)), 24) < hours_lightsoff(2)];
    dt_on = mean_dts_center(diff(mask_lightsoff) == 1) - mean_dts_center(1);
    dt_off = mean_dts_center(diff(mask_lightsoff) == -1) - mean_dts_center(1);
    if numel(dt_off) < numel(dt_on)
        dt_off(end+1) = mean_dts_center(end) - mean_dts_center(1);
    end
    y_lim = YLimFromDataGCA(grid_peth);
    if grid_peth.YLim(1) == 0
        y_lim(1) = 0;
    end
    clear h_patch;
    for i_patch = 1:numel(dt_on)
        h_patch(i_patch) = patch(grid_peth, [repmat(dt_on(i_patch), 1, 2), repmat(dt_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], ColorPicker('lightgray'));
        set(h_patch(i_patch), 'EdgeColor', 'none');
        h_patch(i_patch).FaceAlpha = 0.5;
    end
    
    % Move patches "underneath"
    ch = grid_peth.Children;
    ch_type = get(ch, 'type');
    [~, idx_sort] = sort(ch_type);
    grid_peth.Children = ch(idx_sort);

    % Save figure?

end
