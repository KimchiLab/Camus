function [h_fig, data, x_coords] = CamusSessionsPlotResultsPoster2(tbl_sub, col_group, hour_limit, dur_bin_old, dur_bin_new, str_title, col_bin_data, colors, col_sort, custom_ylabel)

% Check if 'custom_ylabel' is provided; if not, use the default label
if ~exist('custom_ylabel', 'var') || isempty(custom_ylabel)
    custom_ylabel = ''; % Default behavior
end

%% Define various groups & plot settings
plotset = struct();
plotset.groups = tbl_sub(:, col_group);
plotset.mask_data = true(size(plotset.groups, 1), 1);
if isstring(table2array(plotset.groups))
    plotset.mask_data = sum(strlength(table2array(plotset.groups)) == 0, 2) == 0;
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

if exist('col_sort', 'var') && numel(col_sort)
    plotset.sort_vals = tbl_sub.(col_sort);
    plotset.flag_sort = true;
end

plotset.flag_legend = true;
plotset.x_lim = [hours(0) hours(hour_limit(2))];
plotset.plot_var = true;
plotset.font_size = 14;
plotset.text_raster_fontsize = 8;
plotset.line_width = 1;
plotset.boundaries = [0.18 0.97, 0.08 0.95];  % **Preserve original boundaries**
plotset.margins = [0.02 0.02 0.02];  % **Maintain spacing**
plotset.frac_raster_vert = 0.4;
plotset.c_lim_percentile = 5;
plotset.line_width_sep = 3;
plotset.line_color_sep = [1, 0, 0];
plotset.legend_font_size = 16;
plotset.flag_text_raster_labels = true;
plotset.text_raster_labels = tbl_sub.MouseID;

if ~exist('dur_bin_new', 'var')
    dur_bin_new = hours(1);
end

dts_bin_center = tbl_sub.bin_dts_frame;
dts_bin_center = vertcat(dts_bin_center{:});
dts_bin_center.Format = 'h:mm a';
all_dts_start = dts_bin_center(:, 1);
temp_bin_dur = minutes(10);
bin_edges = duration(days(0):temp_bin_dur:days(1));
[hist_val, hist_edges] = histcounts(timeofday(all_dts_start), bin_edges);
[~, idx_max] = max(hist_val);
mean_dts_start = hist_edges(idx_max) + temp_bin_dur/2;
mean_dts_start.Format = 'hh:mm:ss';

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

if ~exist('col_bin_data', 'var')
    mask_bin_data = startsWith(tbl_sub.Properties.VariableNames, 'bin_');
    col_bin_data = tbl_sub.Properties.VariableNames(mask_bin_data);
    col_bin_data = col_bin_data(~contains(col_bin_data, 'bin_dts_frame'));
end

clear h_fig;
for i_col_bin_data = 1:numel(col_bin_data)
    col_data = col_bin_data{i_col_bin_data};
    name_data = col_data(numel('bin_')+1:end);
    
    temp_data = tbl_sub.(col_data);
    temp_data = vertcat(temp_data{:});

    if contains(col_bin_data{i_col_bin_data}, 'NestLikelihood', 'IgnoreCase', true)
        plotset.legend_loc = 'NorthWest';
    else
        plotset.legend_loc = 'NorthEast';
    end

    data = nan(size(temp_data, 1), max(loc_new));
    for i_data = 1:size(temp_data, 1)
        data(i_data, :) = splitapply(@(x)mean(x,'omitnan'), temp_data(i_data, :), findgroups(loc_new));
    end

    h_fig(i_col_bin_data) = figure('Windowstyle', 'docked');
    [grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset);

    % Adjust font sizes to match original function
    grid_raster.YAxis.FontSize = 16;
    
    % Apply Custom Y-Label (Temporary Override)
    if isempty(custom_ylabel)
        grid_peth.YLabel.String = sprintf('%s (au)', name_data);
    else
        grid_peth.YLabel.String = custom_ylabel;
    end
    grid_peth.YLabel.FontSize = 20;  % Match proportions
    grid_peth.YLabel.FontWeight = 'bold';

    plotset.h_legend.FontSize = plotset.font_size * 1.1;

    xlabel(grid_peth, 'Time of session (hr)') 
    grid_peth.XAxis.TickLabelFormat = 'h';
    set(grid_raster, 'TickDir','out');
    try
        grid_raster.XAxis.TickLabelFormat = 'h';
        set([grid_peth, grid_peth], 'XTick', hours(0:1:72));
        % set([grid_peth, grid_peth], 'XTick', hours(0:6:72));
    catch
        set(grid_raster, 'XTick', hours(get(grid_peth, 'XTick')));
        set([grid_peth, grid_peth], 'XTick', 0:6:72);
    end
    grid_raster.XTickLabel = '';

    grid_peth.YLim = [plotset.mid_data_min, plotset.mid_data_max];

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
        h_patch(i_patch).FaceAlpha = 0.7;
    end
    
    % Move patches "underneath"
    ch = grid_peth.Children;
    % Last thing added will be on top, move to bottom
    idx_sort = [(numel(h_patch)+1):numel(ch), 1:numel(h_patch)];
    grid_peth.Children = ch(idx_sort);
    % Now move lines above patches
    ch = grid_peth.Children;
    ch_type = get(ch, 'type');
    [~, idx_sort] = sort(ch_type);
    grid_peth.Children = ch(idx_sort);

    % Convert str_title to filename
    temp_filename = str_title;
    temp_filename = regexprep(temp_filename, '[ :=;,]', '_'); % makeValidName has 63 char limit
    temp_filename = regexprep(temp_filename, '\.', ''); % makeValidName has 63 char limit
    temp_filename = regexprep(temp_filename, '<', 'le'); % makeValidName has 63 char limit
    temp_filename = regexprep(temp_filename, '>', 'ge'); % makeValidName has 63 char limit

    % Save figure?
    camus_dir = CamusDir();
    filename_fig = sprintf('%s__%s__Bin%s', ...
        temp_filename, ...
        matlab.lang.makeValidName(sprintf('Data: %s', name_data)), ...
        strrep(sprintf('%s', dur_bin_new), ' ', ''));
    % ExportPNG(fullfile(camus_dir.fig, filename_fig));
    paper_orient = 'l';
    paper_size = [8 6];
    str_res = '-r600';
    ExportPicFullOrient(fullfile(camus_dir.fig, filename_fig), paper_orient, paper_size, str_res);
end
