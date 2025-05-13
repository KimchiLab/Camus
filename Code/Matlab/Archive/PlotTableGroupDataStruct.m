function [vals, plotset] = PlotTableGroupDataStruct(tbl, field_val, field_major, field_minor, plotset)

% function vals = PlotTableGroupDataStruct(tbl, field_val, field_major, field_minor, plotset.colors, field_text, flag_open)
%
% Function to plot bar graphs of grouped values from a table, along with data labels for each point
% Eyal Kimchi, 2018
%
% Input arguments:
% tbl = Required: Matlab table that can be imported from an Excel table or CSV file
%     The table should be organized in "long" format with column headings, e.g.
%     TextID, Value, GroupMajor, GroupMinor
%     Each data points should have a separate row entry
% field_val = Required: name of field/column with the numerical values to plot (and take average/mean and standard error)
% field_major = Required: name of categorical field for major/between X separation: can be numeric, will be converted to categories
% field_minor = name of categorical field for minor/within X separation: can be numeric, will be converted to categories
% plotset: plotting settings, which includes
%     plotset.colors = plotset.colors used across different categories
%     plotset.field_unite = will unite these values across other fields when making a line plot
%     field_text = name of field to print over each value, e.g. subject names. If 'o' or '.' will plot these markers at values
%     flag_open = Whether to use open bars for a specific bars -- depends on knowing how many bars there should be
%     avg_type = mean vs. median, default mean +/- StdErr
%
% Output arguments:
% vals: Cell array of values by each grouping
%
% % Sample code to run from command line with sample dataset
% tbl = readtable('SampleData.csv');
% vals = PlotTableGroupBar(tbl, 'Value', 'Major', 'Minor', [], 'ID', []);

%% Input Argument checks
if isempty(tbl)
    vals = {};
    return;
end

if nargin < 5 || isempty(plotset)
    plotset = struct;
    if nargin < 4
        field_minor = '';
    end
end

if ~CheckValidStructField(plotset, 'avg_type')
    plotset.avg_type = 'mean';
end
if ~CheckValidStructField(plotset, 'flag_n_only')
    plotset.flag_n_only = false;
end
if ~CheckValidStructField(plotset, 'flag_n_text_below')
    plotset.flag_n_text_below = false;
end
if ~CheckValidStructField(plotset, 'y_scale')
    plotset.y_scale = '';
end
if ~CheckValidStructField(plotset, 'flag_open')
    plotset.flag_open = [];
end
if ~CheckValidStructField(plotset, 'density_bandwith')
    plotset.density_bandwith = 0.5;
end
if ~CheckValidStructField(plotset, 'flag_xtick_major_only')
    plotset.flag_xtick_major_only = false;
end
if ~CheckValidStructField(plotset, 'field_text')
    plotset.field_text = '';
end
if ~CheckValidStructField(plotset, 'field_group')
    plotset.field_group = [];
end
if ~CheckValidStructField(plotset, 'colors')
    plotset.colors = [];
end
if ~CheckValidStructField(plotset, 'field_unite')
    plotset.field_unite = '';
end
if ~CheckValidStructField(plotset, 'plot_type')
    plotset.plot_type = 'violin';
end
if ~CheckValidStructField(plotset, 'legend_loc')
    plotset.legend_loc = 'NorthEast';
end

% if nargin < 8
%     avg_type = 'mean';
%     if nargin < 7
%         flag_open = '';
%         if nargin < 6
%             field_text = '';
%             if nargin < 5
%                 plotset.colors = [];
%                 if nargin < 4
%                     field_minor = '';
%                 end
%             end
%         end
%     end
% end
% plot_type = 'violin';


%% Collect/determine values
% Get major group data/categories
if isfield(plotset, 'order_major') && ~isempty(plotset.order_major)
    field_major_order = sprintf('%sOrder', field_major);
    tbl.(field_major_order) = categorical(tbl.(field_major), plotset.order_major, 'ordinal', true);
else
    field_major_order = field_major;
end
if isfield(plotset, 'field_group') && ~isempty(plotset.field_group) && ...
        isfield(plotset, 'order_group') && ~isempty(plotset.order_group)
    plotset.field_group_order = sprintf('%sOrder', plotset.field_group);
    tbl.(plotset.field_group_order) = categorical(tbl.(plotset.field_group), plotset.order_group, 'ordinal', true);
else
    plotset.field_group_order = plotset.field_group;
end
[group_major, hash_major, num_major] = TableFieldToGroups(tbl, field_major_order);
[group_minor, hash_minor, num_minor] = TableFieldToGroups(tbl, field_minor);

% Get data values for each joint cell of cat major and minor
vals = cell(num_minor, num_major);
rows = cell(size(vals));
for i_col = 1:num_major
    for i_sub = 1:num_minor
        mask = hash_major == i_col & hash_minor == i_sub;
        vals{i_sub, i_col} = table2array(tbl(mask, field_val));
        rows{i_sub, i_col} = find(mask);
    end
end


%% Adjust plotset.colors: Major plotset.colors in columns, Minor plotset.colors in rows
if isempty(plotset.colors) && numel(num_major)
    plotset.colors = ColorGradientContrast(num_major);
    plotset.colors = mat2cell(plotset.colors, ones(size(plotset.colors, 1), 1), 3)';
end
if isnumeric(plotset.colors)
    if max(plotset.colors(:) > 1)
        plotset.colors = plotset.colors / 255;
    end
    plotset.colors = mat2cell(plotset.colors, ones(size(plotset.colors, 1), 1), 3);
end
[num_color_row, num_color_col] = size(plotset.colors);


%% Plot values
font_size = 7;
bar_width = 1/num_minor/3;
margin_adj = bar_width * 2.3;


x_tick = nan(num_minor, num_major);
if plotset.flag_xtick_major_only
    x_tick_label_val = nan(1, num_major);
else
    x_tick_label_val = nan(num_minor, num_major);
end
x_tick_label_str = cell(size(x_tick_label_val));

hold on;
for i_col = 1:size(vals, 2)
    for i_sub = 1:size(vals, 1)
        temp_vals = vals{i_sub, i_col};
        temp_n = sum(~isnan(temp_vals));
        if isempty(temp_vals)
            continue;
        end
        if isempty(field_minor)
            x_tick(i_sub, i_col) = i_col;
            x_tick_label_val(1, i_col) = i_col;
            if plotset.flag_n_only
                x_tick_label_str{i_sub, i_col} = sprintf('%d', temp_n);
            elseif isfield(plotset, 'field_group_order') && ~isempty(plotset.field_group_order)
                x_tick_label_str{i_sub, i_col} = sprintf('%s', StringFromVariousDataTypes(group_major(i_col)));
            else
                x_tick_label_str{i_sub, i_col} = sprintf('%s (n=%d)', StringFromVariousDataTypes(group_major(i_col)), temp_n);
                % x_tick_label{i_sub, i_col} = sprintf('%s (n=%d)', StringFromVariousDataTypes(group_major(i_col)), numel(temp_vals));
                % x_tick_label{i_sub, i_col} = sprintf('%s=%s (n=%d)', field_major, StringFromVariousDataTypes(group_major(i_col)), numel(temp_vals)); % Old style including field name
            end
        else
            x_tick(i_sub, i_col) = i_col + (i_sub - mean([1, num_minor])) * margin_adj;
            if plotset.flag_xtick_major_only
                x_tick_label_val(1, i_col) = i_col;
                if plotset.flag_n_only
                    x_tick_label_str{i_sub, i_col} = sprintf('%d', temp_n);
                else
                    x_tick_label_str{i_sub, i_col} = sprintf('%s (n=%d)', StringFromVariousDataTypes(group_major(i_col)), max(cellfun(@numel, vals(i_sub, i_col))));
                end
            else
                x_tick_label_val(i_sub, i_col) = x_tick(i_sub, i_col);
                if plotset.flag_n_only
                    x_tick_label_str{i_sub, i_col} = sprintf('%d', temp_n);
                else
                    if isfield(plotset, 'field_group_order') && ~isempty(plotset.field_group_order)
                        x_tick_label_str{i_sub, i_col} = sprintf('%s:%s', StringFromVariousDataTypes(group_major(i_col)), StringFromVariousDataTypes(group_minor(i_sub)));
                    else
                        x_tick_label_str{i_sub, i_col} = sprintf('%s:%s (n=%d)', StringFromVariousDataTypes(group_major(i_col)), StringFromVariousDataTypes(group_minor(i_sub)), temp_n);
                    end
                end
            end
        end
    end
end

if strcmpi(plotset.plot_type, 'line') && ~isempty(plotset.field_unite)
    tbl_unstack = unstack(tbl(:, {field_val, field_major_order, field_minor, plotset.field_unite, plotset.field_group_order}), field_val, plotset.field_unite);
    tbl_unstack = sortrows(tbl_unstack, field_major_order);
    temp_data = tbl_unstack{:, ~ismember(tbl_unstack.Properties.VariableNames, {field_major_order, field_minor, plotset.field_group_order})};
    x_coords = x_tick;
    x_coords = x_coords(:);
    mask_valid = ~isnan(x_coords);
    x_coords = x_coords(mask_valid);
    x_coord_label = x_tick_label_str;
    x_coord_label = x_coord_label(:);
    x_coord_label = x_coord_label(mask_valid);
    plotset.text_side = '';

    % Currently: fields x groups in rows, and subjects in cols
    % But need subjects x groups in rows, and fields in cols
    [name_group, ~, hash_group] = unique(tbl_unstack.(plotset.field_group_order));
    data = [];
    temp_groups = [];
    str_group = cell(size(name_group));
    for i_group = 1:max(hash_group)
        mask_group = hash_group == i_group;
        data = [data; temp_data(mask_group, :)'];
        temp_groups = [temp_groups; repmat(name_group(i_group), size(temp_data, 2), 1)];
        str_group{i_group} = sprintf('%s (n=%d)', name_group(i_group), round(median(sum(~isnan(temp_data(mask_group, :))'))));
    end

    [plotset.h_ind, h_text, plotset.h_group, h_err, group_names, group_labels] = PlotMatrixGroup(data, [], temp_groups, plotset.colors, [], plotset);
    %     [h_plot, h_text, h_group, h_err, group_names, group_labels] = PlotMatrixGroup(data, [], [], [], [], plotset);
    set(gca, 'XTick', 1:numel(x_coord_label), 'XTickLabel', x_coord_label);
    ylim([-inf inf]);
    h_legend = legend(plotset.h_group, str_group, 'Box', 'off', 'Location', plotset.legend_loc);
    if isprop(h_legend, 'AutoUpdate')
        h_legend.AutoUpdate = 'off';
    end
else
    % If backwards, flip
    if num_color_row == num_major && num_color_col == num_minor && num_major ~= num_minor
        plotset.colors = plotset.colors';
        [num_color_row, num_color_col] = size(plotset.colors);
    end
    if num_color_col ~= num_major
        if num_color_col == 1
            plotset.colors = repmat(plotset.colors, 1, num_major);
        else
            plotset.colors = ColorGradientContrast(num_major);
            plotset.colors = mat2cell(plotset.colors, ones(size(plotset.colors, 1), 1), 3)';
        end
    end
    [num_color_row, num_color_col] = size(plotset.colors);
    if num_color_row ~= num_minor
        if num_color_row == 1
            plotset.colors = repmat(plotset.colors, num_minor, 1);
        else
            plotset.colors = repmat(plotset.colors{1, :}, num_minor, 1);
        end
    end

    % Check for flag_open: if empty, just plot all bars closed
    if isempty(plotset.flag_open)
        plotset.flag_open = false(size(vals));
    else
        [num_open_row, num_open_col] = size(plotset.flag_open);
        if num_open_col == 1
            plotset.flag_open = repmat(plotset.flag_open, 1, num_major);
        end
        [num_open_row, num_open_col] = size(plotset.flag_open);
        if num_open_row == 1
            plotset.flag_open = repmat(plotset.flag_open, num_minor, 1);
        end
    end
    for i_col = 1:size(vals, 2)
        for i_sub = 1:size(vals, 1)
            temp_vals = vals{i_sub, i_col};
            if isempty(temp_vals)
                continue;
            end
            if strcmpi(plotset.plot_type, 'violin')
                if islogical(temp_vals)
                    temp_vals = double(temp_vals);
                end
                Violin(temp_vals, x_tick(i_sub, i_col), 'ShowData', true, ...
                    'ShowMean', strcmpi(plotset.avg_type, 'mean'), 'ShowNotches', false, ...
                    'Bandwidth', plotset.density_bandwith, ...
                    'ViolinColor', plotset.colors{i_sub, i_col}, 'ViolinAlpha', 0.4, ...
                    'EdgeColor', plotset.colors{i_sub, i_col}, ...
                    'BoxColor', plotset.colors{i_sub, i_col}, ...
                    'MedianColor', plotset.colors{i_sub, i_col}, ...
                    'Width', bar_width);
            else
                if strcmpi(plotset.avg_type, 'median')
                    [plotset.h_bar(i_sub, i_col), h_err] = PlotBarMedIQR(temp_vals, x_tick(i_sub, i_col), plotset.colors{i_sub, i_col}, bar_width);
                elseif startsWith(plotset.avg_type, 'prop', 'IgnoreCase', true)
                    [plotset.h_bar(i_sub, i_col), h_err] = PlotBarProp95CI(temp_vals, x_tick(i_sub, i_col), plotset.colors{i_sub, i_col}, bar_width, plotset.y_scale);
                else
                    [plotset.h_bar(i_sub, i_col), h_err] = PlotBarMeanStdErr(temp_vals, x_tick(i_sub, i_col), plotset.colors{i_sub, i_col}, bar_width);
                end

                if plotset.flag_open(i_sub, i_col)
                    set(plotset.h_bar(i_sub, i_col), 'EdgeColor', plotset.colors{i_sub, i_col});
                    set(plotset.h_bar(i_sub, i_col), 'FaceColor', ColorPicker('white'));
                    set(plotset.h_bar(i_sub, i_col), 'LineWidth', 3);
                end
            end

            % Print text for each value, connect across groups? (* possible future modification)
            if ~isempty(plotset.field_text)
                if numel(plotset.field_text) == 1 && (plotset.field_text == 'o' || plotset.field_text == '.')
                    % Plot points on top of summary values
                    plotset.h_pts{i_col, i_sub} = plot(x_tick(i_sub, i_col), temp_vals, '.');
                    set(plotset.h_pts{i_col, i_sub}, 'Color', ColorDarken(plotset.colors{i_sub, i_col}));
                    set(plotset.h_pts{i_col, i_sub}, 'Marker', plotset.field_text);
                    if plotset.field_text == 'o'
                        set(plotset.h_pts{i_col, i_sub}, 'MarkerSize', 10);
                    else
                        set(plotset.h_pts{i_col, i_sub}, 'MarkerSize', 20);
                    end
                else
                    for i_val = 1:numel(temp_vals)
                        idx_row = rows{i_sub, i_col}(i_val);
                        str_text = StringFromVariousDataTypes(tbl{idx_row, plotset.field_text});
                        h_text = text(x_tick(i_sub, i_col), temp_vals(i_val), str_text);
                        set(h_text, 'FontSize', font_size);
                        set(h_text, 'HorizontalAlignment', 'center');
                        % set(h_text, 'Color', plotset.colors{i_a, i_b}); % Print in black text, otherwise will disappear on bar
                    end
                end
            end
        end
    end
    % Set axes: to limits of text if present. Matlab will not take them into account for auto sizing
    if ~isempty(plotset.field_text)
        y_lim = max(vertcat(vals{:}));
    else
        y_lim = inf;
    end
    axis([0.5 num_major+0.5 0 y_lim]); % 0.5 since centered around each major group
    x_tick = x_tick'; % Flip minor and major for printing
    x_tick_label_val = x_tick_label_val'; % Flip minor and major for printing
    x_tick_label_str = x_tick_label_str'; % Flip minor and major for printing

    if plotset.flag_xtick_major_only
        set(gca, 'XTick', x_tick_label_val);
        set(gca, 'XTickLabel', x_tick_label_str);
    else
        [sort_val, idx_sort] = sort(x_tick(:));
        mask_valid = ~isnan(sort_val);
        set(gca, 'XTick', sort_val(mask_valid));
        temp_label = x_tick_label_str(idx_sort);
        set(gca, 'XTickLabel', temp_label(mask_valid));
    end

    for i_col = 1:size(vals, 2)
        for i_sub = 1:size(vals, 1)
            temp_n = sum(~isnan(vals{i_sub, i_col}));
            if plotset.flag_n_text_below
                plotset.h_text_n(i_sub, i_col) = text(x_tick(i_col, i_sub), 0, sprintf('%d', temp_n));  % Flipped minor and major for printing
                set(plotset.h_text_n(i_sub, i_col), 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
            end
        end
    end
end

% if plotset.flag_n_only
%     for i_col = 1:size(vals, 2)
%         for i_sub = 1:size(vals, 1)
%             % Print n below each value
%             h_n(i_sub, i_col) = text(x_tick(i_sub, i_col), 0.1, sprintf('%d', numel(vals{i_sub, i_col})));
%         end
%     end
% end

if strcmpi(plotset.plot_type, 'violin')
    ylabel(sprintf('%s', field_val));
elseif strcmp(plotset.avg_type, 'median')
    ylabel(sprintf('%s (Med ± IQR)', field_val));
elseif startsWith(plotset.avg_type, 'prop')
    ylabel(sprintf('%s (Proportion ± 95%% CI)', field_val));
else
    ylabel(sprintf('%s (Mean ± StdErr)', field_val));
end
xlabel(sprintf('%s:%s', field_major_order, field_minor));
set(gca, 'TickLabelInterpreter', 'none'); % This makes underscores not print as subscript.
% Using tex or latex interpreter could have other fun features, including color as below, ?multi line with latex
% \color[rgb]{specifier}: https://www.mathworks.com/help/matlab/ref/matlab.graphics.axis.axes-properties.html#budumk7-TickLabelInterpreter
% However, for multi-line with latex inteprerter this will change the font from san serif to a default serif font, which extends the can of worms a bit
% xtickangle(30);  If too many labels that are too long, then it may be helpful to tilt the labels vs. edit them later in another program to separate into lines (can not do in Matlab)
