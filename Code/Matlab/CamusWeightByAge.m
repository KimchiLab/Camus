%% Get table
camus_dir = CamusDir();
[~, tbl_session] = CamusIdentifySessions(camus_dir.spreadsheet);

%% Plot weights
% plotset = struct;
% [vals, plotset] = PlotTableGroupDataStruct(tbl_session, field_val, field_major, field_minor, plotset);
% mask = strcmpi(tbl_session.Sex, 'F');

groups = tbl_session(:, {'Sex', 'Genotype'});
[name_groups, ~, hash_groups] = unique(groups, 'rows');

clf;
hold on;

colors = {ColorPicker('red'); ColorPicker('lightred'); ColorPicker('blue'); ColorPicker('skyblue')};
str_groups = cell(max(hash_groups), 1);
clear h_*;

for i_group = 1:max(hash_groups)
    mask = hash_groups == i_group;
    x = tbl_session.Age_moEst_(mask);
    y = tbl_session.Wt_g_(mask);
    h_plot(i_group) = plot(x, y, '.');
    set(h_plot(i_group), 'Color', colors{i_group}, 'MarkerSize', 20);
%     Fs = 10;
%     [ys, xs] = resample(y,x,Fs, 'pchip'); % sample points must be unique for interp1
%     h_line(i_group) = plot(xs(1:end-1), ys(1:end-1));
%     set(h_line(i_group), 'Color', colors{i_group}, 'LineWidth', 2);
    mdl = fitlm(x,y);
    h_temp = plot(mdl);
    h_line(i_group) = h_temp(2);
%     set(h_line(i_group), 'Color', colors{i_group}, 'LineWidth', 2);
%     set(h_temp(3:4), 'Color', colors{i_group}, 'LineWidth', 1);
    set(h_temp(1), 'Visible', 'off');
    set(h_temp(2:4), 'Color', colors{i_group});
    set(h_temp(2), 'LineWidth', 2);
    set(h_temp(3:4), 'LineWidth', 1);
    
    str_groups{i_group} = sprintf('%s %s', name_groups{i_group, 1}{1}, name_groups{i_group, 2}{1});
end
legend(h_line, str_groups, 'Box', 'off', 'Location', 'southeast');
ylabel('Weight (g)');
xlabel('Age (mo)');
title('');
