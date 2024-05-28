% % Screen for missing data
% % cellfun(@sum, cellfun(@isnan, tbl_sub.bin_MouseCenter_x, 'UniformOutput', false))
% num_nan = sum(isnan(vertcat(tbl_sub.bin_MouseCenter_x{:})), 2);
% mean_nan = mean(isnan(vertcat(tbl_sub.bin_MouseCenter_x{:})), 2);
% mask_nan = mean_nan > 0.9;
% tbl_sub(mask_nan, :)


%% Find prior files: Date alone
dir_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
sub_dir = dir(dir_parent);

num_date_start = 20240517;

t_dir = TimeCounter(numel(sub_dir));
for i_sub = 1:numel(sub_dir)
    dir_files = dir(fullfile(sub_dir(i_sub).folder, sub_dir(i_sub).name));
    filenames = {dir_files.name};
    target = sprintf('[A-Za-z0-9]{4,5}_%8d-[0-9]{6}_Cam', num_date_start);
    poss_match = regexp(filenames, target);
    if sum(cellfun(@numel, poss_match))
        fprintf('Found File!!! %d: %s\n', i_sub, sub_dir(i_sub).name);
    end
    t_dir = t_dir.UpdateStep();
end

%% Find prior files: Date & Camera number
dir_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
sub_dir = dir(dir_parent);

% num_date_start = 20240514; num_cam = 4; % Should be K0057
num_date_start = 20240514; num_cam = 5; % Should be K0062

t_dir = TimeCounter(numel(sub_dir));
for i_sub = 1:numel(sub_dir)
    dir_files = dir(fullfile(sub_dir(i_sub).folder, sub_dir(i_sub).name));
    filenames = {dir_files.name};
    target = sprintf('[A-Za-z0-9]{4,5}_%8d-[0-9]{6}_Cam%02d', num_date_start, num_cam);
    poss_match = regexp(filenames, target);
    if sum(cellfun(@numel, poss_match))
        fprintf('Found File!!! %d: %s\n', i_sub, sub_dir(i_sub).name);
    end
    t_dir = t_dir.UpdateStep();
end


% %% Move/Copy files to prob folder: but make sure not to move correct data
% id_old = '3488';
% 
% dir_old = fullfile(dir_parent, id_old);
% dir_prob = fullfile(dir_parent, id_old, 'Prob');
% if ~exist(dir_prob, 'dir')
%     [success, message, messageid] = mkdir(dir_prob);
% end
% 
% num_date_end = 20240513;
% 
% dir_files = dir(dir_old);
% filenames = {dir_files.name};
% t_date = TimeCoutner(num_date_end - num_date_start + 1);
% for temp_date = num_date_start:num_date_end
%     target = sprintf('%s_%s-[0-9]{6}_Cam%02d', id_old, num2str(temp_date), num_cam);
%     poss_match = regexp(filenames, target);
%     idx_match = find(cellfun(@numel, poss_match) == 1);
%     for i_match = 1:numel(idx_match)
%         filename_old = filenames{idx_match(i_match)};
%         % copyfile(fullfile(dir_old, filename_old), fullfile(dir_new));
%         [STATUS,MESSAGE,MESSAGEID] = movefile(fullfile(dir_old, filename_old), fullfile(dir_prob));
%         if ~STATUS
%             error('!!! Error moving file %s : %s\n', filename_old, message);
%         end
%     end
%     t_date = t_date.UpdateStep();
% end
% 
% 
% %% Rename files
% id_new = '3489';
% dir_new = fullfile(dir_parent, id_new);
% 
% if ~exist(dir_new, 'dir')
%     [success, message, messageid] = mkdir(dir_new);
% end
% 
% dir_files = dir(dir_prob);
% filenames = {dir_files.name};
% t_date = TimeCounter(num_date_end - num_date_start + 1);
% for temp_date = num_date_start:num_date_end
%     target = sprintf('%s_%s-[0-9]{6}_Cam%02d', id_old, num2str(temp_date), num_cam);
%     poss_match = regexp(filenames, target);
%     idx_match = find(cellfun(@numel, poss_match) == 1);
%     for i_match = 1:numel(idx_match)
%         filename_old = filenames{idx_match(i_match)};
%         filename_new = sprintf('%s%s', id_new, filename_old(numel(id_old)+1:end));
%         [STATUS,MESSAGE,MESSAGEID] = copyfile(fullfile(dir_prob, filename_old), fullfile(dir_new, filename_new));
%         if ~STATUS
%             error('!!! Error copying file %s : %s\n', filename_old, message);
%         end
%     end
%     t_date = t_date.UpdateStep();
% end
% 
