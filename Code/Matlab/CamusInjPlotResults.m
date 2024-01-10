%% Load merged data w/Velocities
dir_server_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
dir_summary = fullfile(dir_server_parent, 'Summary');
file_load = dir('DbCamusInjPreprocessVel-%s.mat');
filename_load = file_load(end).name;
tic;
fprintf('Loading %s in %s...\n', filename_load, dir_summary);
load(fullfile(dir_summary, filename_load));
fprintf('Done %.1f sec', toc);


%% Plot subsets of velocity data
% For 1 WT mouse: Plot Saline vs. Scopolamine
% For 1 WT mouse: Plot LPS EColi vs. LPS Salmonella
% For saline: Plot WT: M vs F mice
% For saline: Plot M: WT vs 5xFAD mice
% For saline: Plot F: WT vs 5xFAD mice

clf;
hold on;
clear h_plot;
    h_plot(i_row) = plot(dts_edges(1:end-1)-tbl_sub.dts_inj(i_row), mean_velocity);
    axis tight;
    % Plot dark gray underneath where night
    hours_lightsoff = [9 21];
    mask_lightsoff = [0; hours_lightsoff(1) <= hour(dts_edges(:)) & hour(dts_edges(:)) < hours_lightsoff(2)];
    dt_on = dts_edges(diff(mask_lightsoff) == 1) - tbl_sub.dts_inj(i_row);
    dt_off = dts_edges(diff(mask_lightsoff) == -1) - tbl_sub.dts_inj(i_row);
    if numel(dt_off) < numel(dt_on)
        dt_off(end+1) = dts_edges(end) - tbl_sub.dts_inj(i_row);
    end
    % datenum_on = datenum(dt_on);
    % datenum_off = datenum(dt_off);
    for i_patch = 1:numel(dt_on)
        y_lim = ylim(gca);
        % h_patch = patch(gca, [repmat(datenum_on(i_patch), 1, 2), repmat(datenum_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], repmat(0.5, 1, 3));
        h_patch = patch(gca, [repmat(dt_on(i_patch), 1, 2), repmat(dt_off(i_patch), 1, 2)], [y_lim(1), repmat(y_lim(2), 1, 2), y_lim(1)], repmat(0.5, 1, 3));
        set(h_patch, 'EdgeColor', 'none');
        h_patch.FaceAlpha = 0.1;
    end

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

    % Save summary measures into separate file

%     %% End inj
%     fprintf('%3d/%3d: End Inj %s\n', i_inj, numel(idx_inj_mouse), dts_inj);
%     TimeUpdate(i_inj, numel(idx_inj_mouse), 1, tic_inj);
% end
% fprintf('\n%3d/%3d: End Mouse %s\n', i_mouse, max(hash_mouseid), mouseid{i_mouse});
% TimeUpdate(i_mouse, max(hash_mouseid), 1, tic_mouse);

% Format plot
colors = {ColorPicker('darkblue'); ColorPicker('blue'); ColorPicker('medgray'); ColorPicker('red')};
for i_plot = 1:numel(h_plot)
    h_plot(i_plot).Color = colors{i_plot};
end
set(h_plot, 'LineWidth', 1.5);
legend(h_plot, tbl_sub.Substance, 'Location', 'Northwest', 'Box', 'off');
str_title = sprintf('%s Injections', tbl_sub.MouseID{i_row});
if dur_bin < minutes(1)
    str_title = sprintf('%s (%d sec bins)', tbl_sub.MouseID{i_row}, seconds(dur_bin));
elseif dur_bin < hours(1)
    str_title = sprintf('%s (%d min bins)', tbl_sub.MouseID{i_row}, minutes(dur_bin));
else
    str_title = sprintf('%s (%d hr bins)', tbl_sub.MouseID{i_row}, hours(dur_bin));
end
title(str_title);
xlabel('Time since injection (h:mm)')
ax=gca;
ax.XAxis.TickLabelFormat = 'hh:mm';
ylabel('Velocity (pixels/sec)');
