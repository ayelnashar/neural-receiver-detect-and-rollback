% Exports the original live script to .m and changes ONLY the output folder and log
% name, so the original saved timings are not overwritten.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
src = fullfile(root,'code','original','untitled2.mlx');
dst = fullfile(root,'code','lenovo','L0_session5_full_gpu_v4.m');
out = fullfile(root,'results','lenovo','L0_repro');
export(src, dst, 'Run', false);
t = fileread(dst);
a = 'C:\Users\yelna\Downloads\Paper 3\session5_gpu_out';
b = 'session5_gpu_log.txt';
assert(count(t,a)==1 && count(t,b)==1, 'Unexpected script text');
t = strrep(t, a, out);
t = strrep(t, b, fullfile(out,'L0_log.txt'));
fid = fopen(dst,'w','n','UTF-8'); fwrite(fid,t,'char'); fclose(fid);
run(dst);
