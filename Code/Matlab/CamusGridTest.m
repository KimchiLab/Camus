cd('\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus\GRIDTEST');
% 3 different cameras: 1 frame each
filename = 'GRIDTEST_20240423-100754_Cam00.avi';
vid = VideoReader(filename);
frame = read(vid);

%% Click on some points
close all;
idx_frame = 100;
idx_channel = 1;
imshow(frame(:, :, idx_channel, idx_frame));
name_points = {'NW', 'W', 'SW', 'N', 'C', 'S', 'NE', 'E', 'SE'};
tbl = table;
for i_point = 1:numel(name_points)
    fprintf('Select a square in the %s are of the entire image: \n', name_points{i_point});
    h_rect = getrect();
    fprintf('Width = %.2f pixels, Height = %.1f pixels\n', h_rect(3), h_rect(4));
    tbl{i_point, 'Name'} = name_points(i_point);
    tbl{i_point, 'Width'} = h_rect(3);
    tbl{i_point, 'Height'} = h_rect(4);
end

