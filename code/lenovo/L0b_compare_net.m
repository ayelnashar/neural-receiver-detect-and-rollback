% Is the R2026a example's DeepRx_2M the same network as netR3 in R5_init.mat?
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); addpath(fullfile(root,'code','original'),fileparts(mfilename('fullpath')));
m=load(fullfile(root,'code','mathworks_example_R2026a','DeepRx_2M.mat')); disp(m); f=fieldnames(m);
q=load('C:\Users\yelna\OneDrive\Documents\Matlabfull\paper3_session2\R5_init.mat'); A=q.netR3; B=[];
for k=1:numel(f), if isa(m.(f{k}),'dlnetwork'), B=m.(f{k}); fprintf('network variable: %s\n',f{k}); end, end
assert(~isempty(B),'no dlnetwork in file');
fprintf('layers %d vs %d, learnables %d vs %d, state rows %d vs %d\n',numel(A.Layers),numel(B.Layers),height(A.Learnables),height(B.Learnables),height(A.State),height(B.State));
c=@(t)cellfun(@(x)double(gather(extractdata(x))),t.Value,'UniformOutput',false);
n=@(t)sum(cellfun(@numel,t.Value)); fprintf('parameters %d vs %d\n',n(A.Learnables),n(B.Learnables));
if height(A.Learnables)==height(B.Learnables)
 a=c(A.Learnables); b=c(B.Learnables); same=cellfun(@(x,y)isequal(size(x),size(y)),a,b); fprintf('same-size tensors %d/%d\n',sum(same),numel(same));
 if all(same), fprintf('max abs weight difference %g\n',max(cellfun(@(x,y)max(abs(x(:)-y(:))),a,b))); end
end
if height(A.State)==height(B.State) && height(A.State)>0
 a=c(A.State); b=c(B.State); fprintf('max abs state difference %g\n',max(cellfun(@(x,y)max(abs(x(:)-y(:))),a,b))); end
V=L1_slot(); X=dlarray(V.Xfeat,'SSCB'); ya=extractdata(predict(A,X)); yb=extractdata(predict(B,X));
fprintf('output size [%s] vs [%s]\n',num2str(size(ya)),num2str(size(yb)));
if isequal(size(ya),size(yb)), fprintf('max abs output difference %g (output max %g)\n',max(abs(ya(:)-yb(:))),max(abs(ya(:)))); end
disp(q.R5cfg)
