dir_parent = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus';
sub_dir = dir(dir_parent);

t_dir = TimeCounter(numel(sub_dir));
for i_sub = 1:numel(sub_dir)
    dir_files = dir(fullfile(sub_dir(i_sub).folder, sub_dir(i_sub).name));
    filenames = {dir_files.name};
    % 3450_20231116-073006_Cam06
    % target = '[A-Za-z0-9]{4,5}_20231005-[0-9]{6}_Cam00';
    target = '[A-Za-z0-9]{4,5}_20240508-[0-9]{6}_Cam08';
    poss_match = regexp(filenames, target);
    if sum(cellfun(@numel, poss_match))
        fprintf('Found File!!! %d: %s\n', i_sub, sub_dir(i_sub).name);
    end
    t_dir = t_dir.UpdateStep();
end


%% Rename files
dir_old = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus\3450\Prob';
dir_new = '\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus\K0028';
id_old = '3450';
file_old = dir(fullfile(dir_old, [id_old '*.*']));
id_new = 'K0028';

for i_file = 1:numel(file_old)
    filename_old = file_old(i_file).name;
    if contains(filename_old, 'Backup')
        continue
    else
        filename_new = sprintf('%s%s', id_new, filename_old(numel(id_old)+1:end));
        copyfile(fullfile(dir_old, filename_old), fullfile(dir_new, filename_new));
    end

end

