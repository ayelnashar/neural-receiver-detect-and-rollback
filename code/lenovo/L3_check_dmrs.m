% Mean |dSym|^2 of the DM-RS for every configuration the campaign uses
here=fileparts(mfilename('fullpath')); addpath(fullfile(here,'..','mathworks_example_R2025b'));
for mod=["16QAM","QPSK"], for ap=0:2
 sp=struct('NSizeGrid',26,'SubcarrierSpacing',15,'ModulationType',mod,'CodeRate',658/1024);
 sp=hGetAdditionalSystemParameters(sp,DisplayParameterSummary=false); sp.PUSCH.DMRS.DMRSAdditionalPosition=ap; sp.PUSCH.DMRS.DMRSConfigurationType=1;
 m=[]; for n=0:199, c=sp.Carrier; c.NSlot=n; p=abs(nrPUSCHDMRS(c,sp.PUSCH)).^2; m(end+1,:)=[mean(p) min(p) max(p)]; end %#ok<SAGROW>
 [~,ii]=nrPUSCHIndices(sp.Carrier,sp.PUSCH);
 fprintf('%s AddPos %d: %d pilots, |dSym|^2 over 200 slots: mean %.15f, min %.15f, max %.15f; G=%d\n',mod,ap,numel(p),mean(m(:,1)),min(m(:,2)),max(m(:,3)),ii.G);
end, end
