%% Clear all
clear all
clc

%% Get DeepLabCut sub dir
dir_datacamus = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
dir_sub = dir(dir_datacamus);
dir_sub = dir_sub([dir_sub.isdir]);
dir_sub = dir_sub(~startsWith({dir_sub.name}, '.'));
dir_sub = dir_sub(~startsWith({dir_sub.name}, 'Test'));
dir_sub = dir_sub(~startsWith({dir_sub.name}, 'Summary'));

%% go through subdir
byte_cutoff = 1e5;
t_dir = TimeCounter(numel(dir_sub), 1, 'Dir Sub');
for i_sub = 1:numel(dir_sub)
    dir_name = fullfile(dir_datacamus, dir_sub(i_sub).name);
    dir_csv = dir(fullfile(dir_name, '*_500000.csv'));
    if numel(dir_csv)
        flag_small = find([dir_csv.bytes] < byte_cutoff);
        for i_small = 1:numel(flag_small)
%             fprintf('copy %s \n', );
            file_source = fullfile(dir_datacamus, dir_sub(i_sub).name, [dir_csv(flag_small(i_small)).name(1:end-42) '.avi']);
            dir_target = 'C:\DLC\VideosToProcess';
            fprintf('copy %s %s\n', file_source, dir_target);
            copyfile(file_source, dir_target);
        end
    end
%     t_dir.UpdateStep();
end
fprintf('\nEnd\n\n');