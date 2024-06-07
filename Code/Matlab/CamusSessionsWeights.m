%% PATHs: Go to script/code folder (vs temporarily add to path)
cd(fileparts(matlab.desktop.editor.getActiveFilename)); % Go to script directory/folder
camus_dir = CamusDir();

%% Get table
[~, tbl_session] = CamusIdentifySessions(camus_dir.spreadsheet);

%% Plot weights
% plotset = struct;
% [vals, plotset] = PlotTableGroupDataStruct(tbl_session, field_val, field_major, field_minor, plotset);
% mask = strcmpi(tbl_session.Sex, 'F');

col_groups = {'Sex', 'Genotype'};
groups = tbl_session(:, col_groups);
[name_groups, ~, hash_groups] = unique(groups, 'rows');

clf;
hold on;

% colors = {ColorPicker('red'); ColorPicker('lightred'); ColorPicker('blue'); ColorPicker('lightblue')};
colors = {ColorPicker('tab10red'); ColorPicker('tab10orange'); ColorPicker('tab10blue'); ColorPicker('tab10cyan')};

str_groups = cell(max(hash_groups), 1);
clear h_*;

for i_group = 1:max(hash_groups)
    mask_group = hash_groups == i_group;
    x = tbl_session.Age_moEst_(mask_group);
    y = tbl_session.Wt_g_(mask_group);
    % If plotting data without model:
%     h_plot(i_group) = plot(x, y, '.');
%     set(h_plot(i_group), 'Color', colors{i_group}, 'MarkerSize', 20);
    % If plotting by mice
    [~, ~, hash_mouse] = unique(tbl_session.MouseID(mask_group));
    for i_mouse = 1:max(hash_mouse)
        mask_mouse = hash_mouse == i_mouse;
        h_plot(i_group) = plot(x(mask_mouse), y(mask_mouse), '.-');
        set(h_plot(i_group), 'Color', [colors{i_group}, 0.5], 'MarkerSize', 8);
        set(h_plot(i_group), 'LineWidth', 0.5);
    end

    % Plot as fitted model
%     mdl = fitlm(x,y);
    mdl = fitlm(x,y,'poly3'); % Data seems logarithmic, used poly3 to approximate
%     plotResiduals(mdl, 'fitted'); % With poly1=linear: underfit low and high, overfit mid
    h_temp = plot(mdl); % 1=Data, 2=GroupFit, 3=CI, 4=Also CI?
%     set(h_temp(1), 'Marker', '.', 'MarkerSize', 15);
    set(h_temp([1, 3:4]), 'Visible', 'off');
    set(h_temp(1:4), 'Color', colors{i_group});
    set(h_temp(2), 'LineWidth', 3);
    set(h_temp(3:4), 'LineWidth', 1.5);
    h_line(i_group) = h_temp(2); % Need to store separately for legend
    h_patch(i_group) = patch([h_temp(3).XData, fliplr(h_temp(4).XData)], ...
        [h_temp(3).YData, fliplr(h_temp(4).YData)], colors{i_group});
    
    str_groups{i_group} = sprintf('%s %s (n=%d)', name_groups{i_group, 1}{1}, name_groups{i_group, 2}{1}, max(hash_mouse));
end
set(h_patch, 'FaceAlpha', 0.2);
set(h_patch, 'EdgeColor', 'none');
legend(flipud(h_line(:)), flipud(str_groups(:)), 'Box', 'off', 'Location', 'northwest');
ylabel('Weight (g)');
xlabel('Age (mo)');
axis tight;
title('Weight by Age (Sex x Genotype)');
