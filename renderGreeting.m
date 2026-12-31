function renderGreeting(layout)
% Shared 10-second winter scene. The Story extends the central square.
rng(27)
W=1280; H=720; N=200;
file = fullfile(fileparts(mfilename('fullpath')), layout.file);
[X,Y]=meshgrid(single(1:W),single(1:H));
sky=exp(-((X-640)/650).^2-((Y-555)/350).^2);
base=5+69*sky+9*Y/H;
for k=1:3
    ridge=570+42*k+32*sin(X/126+k)+50*cos(X/267-.5*k)+ ...
        interp1(1:1280,randn(1,W)*3,X(1,:));
    base(Y>ridge)=48-11*k;
end
for x=5:8:1275
    h=(20+125*rand)*(abs(x-640)/640)^2+10;
    y=671+20*rand;
    for j=1:9
        top=y-h+j*h/12;
        rows=round(top):round(top+h*.34);
        rows=rows(rows<=720);
        cols=max(1,x-35):min(W,x+35);
        mask=abs(cols-x)<(rows'-top)*(.24+.034*j);
        patch=base(rows,cols);
        patch(mask)=8;
        base(rows,cols)=patch;
    end
end
drift=695+11*sin(X/108)+6*cos(X/65);
map=[interp1([0 30 80 135 179],[2 6 30;7 26 59;28 79 127;124 192 229;247 253 255],0:179)
    interp1([0 24 54 75],[17 29 48;158 110 52;250 211 137;255 253 231],0:75)]/255;
six=letters('6',275,341,'Georgia',0);
seven=letters('7',275,341,'Georgia',0);
% Position individual glyphs in equal cells
fixed=zeros(H,W,'single');
digits='202';
for j=1:3
    fixed=fixed+circshift(letters(digits(j),275,341,'Georgia',0),[0 162*(j-2.5)]);
end
six=circshift(six,[0 243]); seven=circshift(seven,[0 243]);
bye=letters('GOODBYE',35,layout.headingY,'Segoe UI',12);
happy=letters('HAPPY NEW YEAR',35,layout.headingY,'Segoe UI',10);
if layout.portrait
    wish=letters('Wishing You a Year Filled',40,515,'Georgia',0);
    wish=wish+letters('With Possibilities',40,570,'Georgia',0);
else
    wish=letters('Wishing You a Year Filled With Possibilities',36,521,'Georgia',0);
end
[a,b]=find(six>.45); [c,d]=find(seven>.45);
idx=randi(numel(a),3500,1); dest=randi(numel(c),3500,1);
phase=rand(600,1); speed=randi(3,600,1); pos=rand(600,1)*W;
angle=rand(100,5)*2*pi; radius=65+85*rand(100,5);
smooth=@(z) min(1,max(0,z)).^2.*(3-2*min(1,max(0,z)));
% Precompute the horizontal positions. Story flakes keep the same x throughout.
snowSize = [720 1280];
if layout.portrait
    snowSize = [1280 720];
    pos = pos * 720/1280;
end
columns = pos;
if layout.sway > 0
    swayPhase = rand(size(pos));
    swayWidth = layout.sway * (1 + 2*rand(size(pos))) / 3;
end
centers = layout.fireworks;
for f=0:N-1
    t=f/20;
    u=smooth((t-2)/1.8);
    show=smooth(t/.65)*smooth((10-t)/.85);
    ice=base;
    gold=zeros(H,W,'single');
    depth=43*smooth(t/8)*smooth((10-t)/1.6);
    ice=max(ice,(143+32*exp(-abs(Y-drift+depth)/9)).*smooth((Y-drift+depth)/3));
    for j=1:5
        age=t-[3.35 3.85 4.48 5.2 5.85];
        q=age(j);
        if q>0 && q<2.2
            for tail=0:5
                s=max(0,q-.023*tail);
                r=radius(:,j)*(1-exp(-2.6*s));
                xx=centers(j,1)+r.*cos(angle(:,j));
                yy=centers(j,2)+r.*sin(angle(:,j))+39*s^2;
                burst=splat(xx,yy,1.15)*smooth(1-q/2.2)*55*exp(-tail/2);
                if mod(j,2), gold=gold+burst; else, ice=ice+burst*2; end
            end
        end
    end
    snow = zeros(snowSize,'single');
    % Three snow layers wrap vertically after whole trips down the screen.
    rotation = 0;
    if layout.sway > 0
        rotation = 2*pi*t/10;
        columns = pos + swayWidth.*sin(rotation + 2*pi*swayPhase);
    end
    for j=1:3
        ids=speed==j;
        xx = columns(ids);
        yy = mod(phase(ids) + j*t/10, 1) * (snowSize(1)+20) - 10;
        snow = snow + splat(xx,yy,.45*j,snowSize)*(32+18*j);
        if j==3
            for k=0:5
                theta=k*pi/3+rotation+phase(ids)*9;
                snow = snow + splat(xx+4*cos(theta),yy+4*sin(theta),.85,snowSize)*26;
            end
        end
    end
    if ~layout.portrait
        ice = ice + snow;
    end
    % Dissolve the six into gold particles and gather them into a seven.
    mask=fixed+six*smooth(1-2*u)+seven*smooth(2*u-1);
    if u>0 && u<1
        swirl=sin(pi*u);
        xx=b(idx)*(1-u)+d(dest)*u+swirl*95*cos(6*u+idx);
        yy=a(idx)*(1-u)+c(dest)*u+swirl*75*sin(6*u+idx);
        gold=gold+splat(xx,yy,1.2)*swirl*65;
    end
    titleMask=bye*smooth((2.5-t)/.6)+happy*smooth((t-3.45)/.7);
    ice=ice+show*180*(titleMask+wish*smooth((t-4.25)/.8));
    shine=exp(-((X-210-245*(t-2))/75).^2);
    gold=gold+show*(mask.*(56+10*cos(Y/24)+19*shine)+ ...
        24*imgaussfilt(mask,12,'FilterSize',49,'FilterDomain','spatial'));
    frame=uint8(min(179,ice+gold*.45));
    lit=gold>4;
    frame(lit)=180+uint8(min(75,gold(lit)+ice(lit)*.22));
    if layout.portrait
        frame = storyFrame(frame,base) + uint8(snow);
    end
    if f==0
        imwrite(frame,map,file,'gif','LoopCount',Inf,'DelayTime',.05);
    else
        imwrite(frame,map,file,'gif','WriteMode','append','DelayTime',.05);
    end
end
info=imfinfo(file);
assert(numel(info)==N)
assert(all([info.DelayTime]==5))
frames=imread(file,'Frames',[1 30 59 85 145 200]);
assert(size(frames,4)==6)
end

function portrait = storyFrame(frame,base)
% Extend the sky and snowbank before adding full-height snow.
    portrait=zeros(1280,720,'uint8');
    portrait(401:1120,:)=frame(:,281:1000);
    portrait(1:400,:)=uint8(single(base(1,281:1000)).*single((1:400)'/400)+2);
    portrait(1121:end,:)=repmat(uint8(linspace(143,114,160)'),1,720);
end

function mask=letters(str,sizePx,y,font,spacing)
fig=figure('Visible','off','Position',[1 1 1280 720],'Color','black');
cleanup=onCleanup(@()close(fig));
ax=axes(fig,'Position',[0 0 1 1],'Visible','off','XLim',[0 1280],'YLim',[0 720]);
if spacing>0
    for i=1:length(str)
        text(ax,640+(i-(length(str)+1)/2)*(spacing+sizePx*.79),720-y,str(i),'FontName',font,'FontUnits','pixels','FontSize',sizePx,'HorizontalAlignment','center','Color','white')
    end
else
    text(ax,640,720-y,str,'FontName',font,'FontUnits','pixels','FontSize',sizePx,'HorizontalAlignment','center','Color','white')
end
rgb=print(fig,'-RGBImage','-r0');
mask=single(imresize(rgb(:,:,1),[720 1280]))/255;
end

function layer=splat(x,y,sigma,canvas)
if nargin < 4
    canvas = [720 1280];
end
layer = zeros(canvas,'single');
for i=1:numel(x)
    col=max(1,round(x(i))-4):min(canvas(2),round(x(i))+4);
    row=max(1,round(y(i))-4):min(canvas(1),round(y(i))+4);
    if isempty(row)||isempty(col), continue,end
    layer(row,col)=layer(row,col)+exp(-((col-x(i)).^2+(row'-y(i)).^2)/(2*sigma^2));
end
end
