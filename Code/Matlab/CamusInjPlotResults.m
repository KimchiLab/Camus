%% Load merged data w/Velocities
dir_server_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
dir_summary = fullfile(dir_server_parent, 'Summary');
file_load = dir(fullfile(dir_summary, 'DbCamusInjPreprocessVel-*.mat'));
filename_load = file_load(end).name;
tic;
fprintf('Loading %s from %s ...\n', filename_load, dir_summary);
load(fullfile(dir_summary, filename_load));
fprintf('Done %.1f sec\n', toc);


%% Plot subsets of velocity data
data = tbl_sub.velocity_binned;
mask_valid = cellfun(@numel, data) > 0;
data = [data{:}]';

dts_edges = tbl_sub.dts_edges;
dts_edges = vertcat(dts_edges{:});

% % Reformat bins if needed
% % dur_bin_new = minutes(30); % To rebin
% dur_bin_new = hours(2); % To rebin
% dur_edges_new = hours(0):dur_bin_new:hours(hour_post);
% dts_edges_new = tbl_sub.dts_inj(i_row) + dur_edges_new;
% loc_new = discretize(tbl_sub.dts_edges{i_row}(2:end), dts_edges_new);
% if max(loc_new) < numel(dts_edges_new)-1
%     temp_add = numel(max(loc_new)+1:numel(dts_edges_new)-1);
%     loc_new(end + (1:temp_add)) = max(loc_new)+1:numel(dts_edges_new)-1;
%     velocity_new(end + (1:temp_add)) = NaN; 
% end
% velocity_new = splitapply(@nanmean, velocity_new, findgroups(loc_new)');

% Come up with consensus x coordinates
x_coords = mean(dts_edges(:, 2:end));
x_coords.Format = 'HH:mm';

clf;
plotset = struct();
plotset.groups = tbl_sub.Substance; % remove missing data sessions
plotset.colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('medgray'); ColorPicker('red')};
% plotset.groups = tbl_sub.Genotype; % remove missing data sessions
% plotset.colors = {ColorPicker('red'); ColorPicker('gray')};
% plotset.groups = tbl_sub.Sex; % remove missing data sessions
% plotset.colors = {ColorPicker('red'); ColorPicker('blue')};

plotset.groups = plotset.groups(mask_valid); % remove missing data sessions
% plotset.mask_data = plotset.
plotset.flag_legend = true;
plotset.label_y_peth = 'Velocity (pixels/sec)';

% [grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset, grid_raster, grid_peth);
[grid_raster, grid_peth, plotset] = PlotRastersImagePethStruct(data, x_coords, plotset);


%% Plot subsets of velocity data
% For 1 WT mouse: Plot Saline vs. Scopolamine
% For 1 WT mouse: Plot LPS EColi vs. LPS Salmonella
% For saline: Plot WT: M vs F mice
% For saline: Plot M: WT vs 5xFAD mice
% For saline: Plot F: WT vs 5xFAD mice

% name_lightdark = 'Dark';
% name_substance = {'Sal', 'Scop', 'LPS'};
% name_substance = {'Sal'};
% name_mouse = {'3498'};
% name_mouse = {}; % For all mice leave empty

% name_mouse = {'3450', '3452', '3498'}; % subset of mice
name_mouse = tbl_sub.MouseID; % All mice

mask = true(size(tbl_sub, 1), 1);
mask_mouse = ismember(tbl_sub.MouseID, name_mouse);
mask = mask & mask_mouse;
idx_mask = find(mask);

% dur_bin_new = minutes(30); % To rebin
dur_bin_new = hours(2); % To rebin

clf;
hold on;
clear h_*;
for i_mask = 1:numel(idx_mask)
    i_row = idx_mask(i_mask);
    
    % Convert to histogram over time
    velocity_new = tbl_sub.velocity_binned{i_row};
    if isempty(velocity_new)
        continue;
    end
    dur_edges_new = hours(0):dur_bin_new:hours(hour_post);
    dts_edges_new = tbl_sub.dts_inj(i_row) + dur_edges_new;
    loc_new = discretize(tbl_sub.dts_edges{i_row}(2:end), dts_edges_new);
    if max(loc_new) < numel(dts_edges_new)-1
        temp_add = numel(max(loc_new)+1:numel(dts_edges_new)-1);
        loc_new(end + (1:temp_add)) = max(loc_new)+1:numel(dts_edges_new)-1;
        velocity_new(end + (1:temp_add)) = NaN; 
    end
    velocity_new = splitapply(@nanmean, velocity_new, findgroups(loc_new)');

    h_plot(i_mask) = plot(dts_edges_new(1:end-1) - tbl_sub.dts_inj(i_row), velocity_new);
    axis tight;

    % Plot dark gray underneath where night
    hours_lightsoff = [9 21];
    mask_lightsoff = [0; hours_lightsoff(1) <= hour(tbl_sub.dts_edges{i_row}(:)) & hour(tbl_sub.dts_edges{i_row}(:)) < hours_lightsoff(2)];
    dt_on = tbl_sub.dts_edges{i_row}(diff(mask_lightsoff) == 1) - tbl_sub.dts_inj(i_row);
    dt_off = tbl_sub.dts_edges{i_row}(diff(mask_lightsoff) == -1) - tbl_sub.dts_inj(i_row);
    if numel(dt_off) < numel(dt_on)
        dt_off(end+1) = tbl_sub.dts_edges{i_row}(end) - tbl_sub.dts_inj(i_row);
    end
    for i_patch = 1:numel(dt_on)
        y_lim = ylim(gca);
        % h_patch = patch(gca, [repmat(datenum_on(i_patch), 1, 2), repmat(datenum_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], repmat(0.5, 1, 3));
        h_patch(i_mask) = patch(gca, [repmat(dt_on(i_patch), 1, 2), repmat(dt_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], ColorPicker('lightgray'));
        set(h_patch(i_mask), 'EdgeColor', 'none');
        h_patch(i_mask).FaceAlpha = 0.5 / (numel(idx_mask) ^ 0.5);
    end
end

% %% Format plot
% For substances:
trans = 0.5;
colors = CamusInjColors(tbl_sub.Substance(idx_mask));
for i_plot = 1:numel(h_plot)
    if isprop(h_plot(i_plot), 'Type') && strcmpi(h_plot(i_plot).Type, 'line')
        h_plot(i_plot).Color = [colors{i_plot} trans];
        set(h_plot(i_plot), 'LineWidth', 1.5);
    end
end
legend(h_plot(1:numel(unique(tbl_sub.Substance(idx_mask)))), unique(tbl_sub.Substance(idx_mask)), 'Location', 'Northwest', 'Box', 'off');

% Put patches "underneath"
ax = gca;
ch = ax.Children;
ch_type = get(ch, 'type');
[~, idx_sort] = sort(ch_type);
ax.Children = ch(idx_sort);

str_title = sprintf('Injections');
if dur_bin < minutes(1)
    str_title = sprintf('%s (%d sec bins)', str_title, seconds(dur_bin));
elseif dur_bin < hours(1)
    str_title = sprintf('%s (%d min bins)', str_title, minutes(dur_bin));
else
    str_title = sprintf('%s (%d hr bins)', str_title, hours(dur_bin));
end
title(str_title);
xlabel('Time since injection (h:mm)')
ax=gca;
ax.XAxis.TickLabelFormat = 'hh:mm';
ylabel('Velocity (pixels/sec)');

