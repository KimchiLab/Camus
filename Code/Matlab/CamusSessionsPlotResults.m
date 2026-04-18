function [h_fig, data, x_coords] = CamusSessionsPlotResults(tbl_sub, col_group, hour_limit, dur_bin_old, dur_bin_new, str_title, col_bin_data, colors, dir_save, size_fig, col_sort, str_filename, col_report_breakdown)

%% Define various groups & plot settings
% Define basic plot settings
plotset = struct();

% Define plotting groups: The plots will be split by the various values in this field
plotset.groups = tbl_sub(:, col_group);
if numel(unique(plotset.groups)) > 1
    plotset.flag_legend = true;
else
    plotset.flag_legend = false;
end

if ~exist('str_title', 'var')
    str_title = '';
end
if ~exist('colors', 'var')
    colors = {
        ColorPicker('tab10red')
        ColorPicker('tab10purple')
        ColorPicker('tab10blue')
        ColorPicker('tab10green')
        ColorPicker('tab10orange')
        ColorPicker('tab10brown')
        ColorPicker('tab10pink')
        ColorPicker('tab10gray')
        ColorPicker('tab10cyan')
        ColorPicker('tab10yellow')
        };
end
plotset.colors = colors;
plotset.colormap = ColormapViridis();
% plotset.colormap = ColormapMagma();
% plotset.colormap = ColormapPlasma();
% plotset.colormap = cividis();
% plotset.colormap = mako();
% plotset.colormap = crest();
% plotset.colormap = flare();
% plotset.colorbar = true;
plotset.colorbar = false;
plotset.colorbar_scale = 1;

if exist('col_sort', 'var') && numel(col_sort)
    plotset.sort_vals = tbl_sub.(col_sort);
    plotset.flag_sort = true;
end
if exist('col_report_breakdown', 'var') && numel(col_report_breakdown)
    plotset.sub_classes = tbl_sub.(col_report_breakdown);
    plotset.flag_sub_classes = true;
end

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
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('medgray'); ColorPicker('red')};

% % Define joint plotting groups based on more than one table column
% plotset.groups = tbl_sub(:, {'LightDark', 'Substance'});
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('red'); ColorPicker('blue'); ColorPicker('orange')};
% plotset.groups = tbl_sub(:, {'LightDark', 'Sex'});
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('red'); ColorPicker('blue'); ColorPicker('orange')};
% plotset.groups = tbl_sub(:, {'Genotype', 'Sex'});
% plotset.colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('red'); ColorPicker('orange')};

% Define mask of what to plot: Only values meeting the criteria will be plotted,
% plotset.mask_data = true(size(tbl_sub, 1), 1);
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
plotset.flag_title = true;
plotset.patch_dark_alpha = 0.5;
% plotset.flag_title = false; % cfos poster
% plotset.patch_dark_alpha = 0; % cfos poster

plotset.legend_loc = 'NorthEast';
plotset.x_lim = [hours(0) hours(hour_limit(2))];
% plotset.plot_var = false;
plotset.plot_var = true;
plotset.font_size = 14;
% plotset.font_size = 18; % cfos poster
plotset.title_font_size = 8;
plotset.text_raster_fontsize = 8;
% plotset.line_width = 0.5;
plotset.line_width = 1;
plotset.line_color_sep = [0.9 0 0];
% plotset.boundaries = [0.7 0.9 0.75 0.9];
% plotset.boundaries = [0.13 0.97, 0.08 0.95];
% plotset.boundaries = [0.18 0.99, 0.08 0.95];
% plotset.boundaries = [0.18 0.97, 0.10 0.95];
plotset.boundaries = [0.2 0.98, 0.13 0.96];
% plotset.boundaries = [0.24 0.96, 0.13 0.96]; % cfos poster
% plotset.margins = [0.02 0.02 0.02];
plotset.margins = [0.02 0.02 0.05];
plotset.frac_raster_vert = 0.4;
plotset.c_lim_percentile = 5; % Percentile for color limits
% plotset.plot_individual = true;
% plotset.smooth_win = 30;
plotset.legend_font_size = 14;
plotset.color_bg = repmat(0.99 , 1, 3);

% If you want to display mouse IDs next to each row:
% plotset.flag_text_raster_labels = true;
plotset.flag_text_raster_labels = false;
% plotset.text_raster_labels_side = 'left';
plotset.text_raster_labels = tbl_sub.MouseID;
% temp_mat = cell2mat(tbl_sub{:, {'MouseID', 'Sex'}}); % Doesn't work with mix of numbers and letters
% plotset.text_raster_labels = mat2cell(temp_mat, ones(height(temp_mat), 1), width(temp_mat));

% If you want to display color bar "keys" next to groups of rows
plotset.flag_line_label = true;
plotset.line_label_width = 15;

% If you want present y_limits based on field, set below
plotset.flag_y_limits = true;

%% Prep/reformat data
if ~exist('dur_bin_new', 'var')
    % Reformat bins if needed
    % dur_bin_new = minutes(1); % To rebin
    dur_bin_new = minutes(10); % To rebin
    % dur_bin_new = minutes(30); % To rebin
    % dur_bin_new = hours(1); % To rebin
    % dur_bin_new = hours(2); % To rebin
    % dur_bin_new = hours(4); % To rebin
end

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
% dur_center_old = hours(0) + dur_bin_old/2:dur_bin_old:hours(hour_limit(2));
dur_center_old = 0+dur_bin_old/2:dur_bin_old:dur_bin_old*size(dts_bin_center, 2);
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
if ~exist('col_bin_data', 'var')
    mask_bin_data = startsWith(tbl_sub.Properties.VariableNames, 'bin_');
    col_bin_data = tbl_sub.Properties.VariableNames(mask_bin_data);
    col_bin_data = col_bin_data(~contains(col_bin_data, 'bin_dts_frame'));
end

clear h_fig;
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

    % Legend location adjustment
    if contains(col_bin_data{i_col_bin_data}, 'NestLikelihood', 'IgnoreCase', true)
        plotset.legend_loc = 'NorthWest';
    else
        plotset.legend_loc = 'NorthEast';
    end

    % Plot data
    h_fig(i_col_bin_data) = figure('Windowstyle', 'docked');
    % h_fig(i_col_bin_data) = clf;
    % h_fig(i_col_bin_data).WindowStyle = 'docked';
    [grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset);

    % X Axis: Ticks & label
    % xlabel(grid_peth, 'Time of session (h:mm)')
    % grid_peth.XAxis.TickLabelFormat = 'hh:mm';
    set(grid_raster, 'TickDir','out');
    try
        grid_raster.XAxis.TickLabelFormat = 'hh:mm';
    catch
        fprintf('Warning: Unable to switch x axis to duration format\n');
        set(grid_raster, 'XTick', hours(get(grid_peth, 'XTick')));
    end
    if isduration(plotset.x_lim(end))
        if hours(plotset.x_lim(end)) <= 3
            grid_peth.XTick = hours(0:0.25:hours(plotset.x_lim(end)));
            grid_peth.XAxis.TickLabelFormat = 'm';
            xlabel(grid_peth, 'Time of session (min)')
        elseif hours(plotset.x_lim(end)) <= 6
            grid_peth.XTick = hours(0:0.5:6);
            grid_peth.XAxis.TickLabelFormat = 'h';
            % grid_peth.XAxis.TickLabelFormat = 'hh:mm';
            xlabel(grid_peth, 'Time of session (hours)')
        elseif hours(plotset.x_lim(end)) <= 12
            grid_peth.XTick = hours(0:1:12);
            grid_peth.XAxis.TickLabelFormat = 'h';
            xlabel(grid_peth, 'Time of session (hours)')
        elseif hours(plotset.x_lim(end)) <= 24
            grid_peth.XTick = hours(0:2:24);
            grid_peth.XAxis.TickLabelFormat = 'h';
            xlabel(grid_peth, 'Time of session (hours)')
        elseif 1 < days(plotset.x_lim(end)) && days(plotset.x_lim(end)) <= 3
            grid_peth.XTick = days(0:0.25:3);
            grid_peth.XAxis.TickLabelFormat = 'h';
            xlabel(grid_peth, 'Time of session (hours)')
        elseif 3 < days(plotset.x_lim(end)) && days(plotset.x_lim(end)) <= 7
            grid_peth.XTick = days(0:0.5:7);
            grid_peth.XAxis.TickLabelFormat = 'h';
            xlabel(grid_peth, 'Time of session (hours)')
        elseif days(plotset.x_lim(end)) > 7
            grid_peth.XAxis.TickLabelFormat = 'd';
            xlabel(grid_peth, 'Time of session (days)')
        end
        set(grid_raster, 'XTick', get(grid_peth, 'XTick'));
        set(grid_raster, 'XTickLabel', get(grid_peth, 'XTickLabel'));
        grid_raster.XTickLabel = ''; % causes problems with colorbar alignments
        raster_pos = grid_raster.Position;
        peth_pos = grid_peth.Position;
        raster_pos(3) = peth_pos(3); % Match width
        grid_raster.Position = raster_pos;
    end

    % Plot Title
    if plotset.flag_title
        % str_title = str_title;
        % if exist('str_mask', 'var') && numel(str_mask)
        %     str_title = sprintf('%s: %s', str_title, str_mask);
        % end
        if numel(str_title)
            % temp_title = sprintf('%s; ', str_title);
            temp_title = sprintf('%s', str_title);
        else
            % temp_title = '';
            temp_title = sprintf('Data:%s', temp_title, name_data);
        end
        % temp_title = sprintf('%sData:%s', temp_title, name_data);

        h_title = title(grid_raster, temp_title);
        set(h_title, 'FontSize', plotset.title_font_size);
        % Readjust title based on X limits
        title_width = h_title.Extent(3);
        ver_matlab = ver('MATLAB');
        date_matlab = datetime(ver_matlab.Date);
        if isduration(plotset.x_lim)
            % Not yet clear when this will be specified as hours vs days
            if strcmp(plotset.x_lim.Format, 'h')
                plot_width = diff(hours(xlim(grid_peth)));
            elseif strcmp(plotset.x_lim.Format, 'd')
                plot_width = diff(days(xlim(grid_peth)));
            elseif strcmp(plotset.x_lim.Format, 'm')
                plot_width = diff(minutes(xlim(grid_peth)));
            elseif strcmp(plotset.x_lim.Format, 's')
                plot_width = diff(seconds(xlim(grid_peth)));
            else
                fprintf('Duration format %s not recognized!!!\n', plotset.x_lim.Format);
            end
            if title_width > plot_width
                title_font_ratio = plot_width / title_width;
                set(h_title, 'FontSize', plotset.font_size * title_font_ratio);
            end
        end

    end

    plotset.h_legend.FontSize = plotset.font_size;
    plotset.h_colorbar_raster.FontSize = plotset.font_size/2;

    % Y axis adjustment
    % grid_peth.YLim = [-inf inf];
    grid_peth.YLim = [plotset.mid_data_min, plotset.mid_data_max];

    % Set some standardized y limits
    if plotset.flag_y_limits
        if contains(col_data, 'Velocity', 'IgnoreCase', true)
            grid_peth.YLim = [0 200];
            grid_raster.CLim = grid_peth.YLim; % Adjust/map set y limits
        elseif contains(col_data, 'Likelihood', 'IgnoreCase', true)
            grid_peth.YLim = [0 1];
            grid_raster.CLim = grid_peth.YLim; % Adjust/map set y limits
        elseif contains(col_data, 'nest', 'IgnoreCase', true)
            grid_peth.YLim = [0 1];
            grid_raster.CLim = grid_peth.YLim; % Adjust/map set y limits
        else
            % Use regular limits
        end
    end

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
    if grid_peth.YLim(2) > y_lim(2)
        y_lim(2) = grid_peth.YLim(2);
    end
    clear h_patch;
    for i_patch = 1:numel(dt_on)
        h_patch(i_patch) = patch(grid_peth, [repmat(dt_on(i_patch), 1, 2), repmat(dt_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], ColorPicker('lightgray'));
        set(h_patch(i_patch), 'EdgeColor', 'none');
        h_patch(i_patch).FaceAlpha = plotset.patch_dark_alpha;
    end

    % Move patches "underneath"
    ch = grid_peth.Children;
    ch_type = get(ch, 'type');
    [~, idx_sort] = sort(ch_type);
    grid_peth.Children = ch(idx_sort);

    % Convert str_title to filename
    if exist('str_filename', 'var') && numel(str_filename)
        temp_filename = str_filename;
    else
        temp_filename = str_title;
    end
    temp_filename = regexprep(temp_filename, '[ :=;,]', '_'); % makeValidName has 63 char limit
    temp_filename = regexprep(temp_filename, '\.', ''); % makeValidName has 63 char limit
    temp_filename = regexprep(temp_filename, '/', ''); % makeValidName has 63 char limit
    temp_filename = regexprep(temp_filename, '*', ''); % makeValidName has 63 char limit

    % Save figure?
    if ~exist('dir_save', 'var') || isempty(dir_save)
        camus_dir = CamusDir();
        dir_save = camus_dir.fig;
    end
    if ~exist(dir_save, 'dir')
        mkdir(dir_save)
    end
    filename_fig = sprintf('%s__%s__Bin%s__Hour%dto%d', ...
        temp_filename, ...
        matlab.lang.makeValidName(sprintf('Data: %s', name_data)), ...
        strrep(sprintf('%s', dur_bin_new), ' ', ''), hour_limit(1), hour_limit(2));
    filename_fig = strrep(filename_fig, '>', '');
    filename_fig = strrep(filename_fig, '<', '');

    if ~exist('size_fig', 'var')
        size_fig = [];
    end

    % pause(1); % To allow settings to "take" before saving
    ExportPNG(fullfile(dir_save, filename_fig), size_fig);
    % ExportPicFullOrient(fullfile(camus_dir.fig, filename_fig));
end
