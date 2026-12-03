"""Four optional rooms. Append-only geometry and existing VrkSpot placement markers."""
ROOMS = [
 dict(index=0,map='MAP02',name='LISTENING_ROOM',title='The listening room',source='GARAGE',door=(1616,720,1648,816),entry=(1648,720,1712,816),room=(1712,640,2096,1024),reward=(1904,832),clue=(1576,768),angle=0,wall='P4SONW',floor='VHFLOOR',ceiling='VHCEIL',face='P4GARWL',plinth='VWOODF',light=152,colour=0xD6B0FF,reward_class='VrkPrismSpectacles'),
 dict(index=1,map='MAP03',name='CABIN_DEN',title='The hidden boot room',source='INSIDE',door=(256,-3600,288,-3504),entry=(288,-3600,352,-3504),room=(352,-3728,736,-3344),reward=(544,-3536),clue=(216,-3552),angle=0,wall='P3ROCK',floor='P3WOODF',ceiling='P3CEIL',face='P3CABIN',plinth='P3ICE',light=144,colour=0xB0D8FF,reward_class='VrkMoonstepBoots'),
 dict(index=2,map='MAP05',name='LOST_PROPERTY',title='Unclaimed effects',source='LOBBY',door=(-32,1216,0,1312),entry=(-96,1216,-32,1312),room=(-480,1072,-96,1456),reward=(-288,1264),clue=(40,1264),angle=180,wall='PQSHELF',floor='PQWOODF',ceiling='PQCEIL',face='PQLOBBY',plinth='PQWOODF',light=128,colour=0xFFD59B,reward_class='VrkPocketThunderclap'),
 dict(index=3,map='MAP05',name='QUIET_BOOTH',title='The quiet hearing room',source='F1_ROOM',door=(4408,640,4440,736),entry=(4440,640,4504,736),room=(4504,496,4888,880),reward=(4696,688),clue=(4368,688),angle=0,wall='PQGLASS',floor='PQOFFLR',ceiling='PQCEIL',face='PQCUBE',plinth='PQWOODF',light=144,colour=0xB8FFE0,reward_class='VrkMercyBell'),
]

def add_rooms(M, map_name):
    for r in ROOMS:
        if r['map'] != map_name: continue
        n='SECRET_'+r['name'];i=r['index'];x0,y0,x1,y1=r['room'];cx,cy=r['reward']
        M.door(n+'_DOOR',r['door'],0,face=r['face'],tag=1701+i,secret=True,light=128)
        common=dict(ftex=r['floor'],ctex=r['ceiling'],wall=r['wall'],header=r['wall'],riser=r['wall'],color=r['colour'])
        M.S(n+'_ENTRY',M.rect(*r['entry']),0,128,light=112,special=M.SECRET,**common)
        # Four bands surround a low, walkable stone or timber pedestal. No polygon holes.
        for suffix,box in [('S',(x0,y0,x1,cy-32)),('N',(x0,cy+32,x1,y1)),('W',(x0,cy-32,cx-32,cy+32)),('E',(cx+32,cy-32,x1,cy+32))]:
            M.S(n+'_'+suffix,M.rect(*box),0,160,light=r['light'],**common)
        plinth=dict(common);plinth['ftex']=r['plinth'];plinth['riser']=r['plinth']
        M.S(n+'_PEDESTAL',M.rect(cx-32,cy-32,cx+32,cy+32),16,160,light=216,**plinth)
        M.THINGS += [('VrkSpot',cx,cy,0,{'arg0':1701+i,'arg1':i}),('VrkSpot',*r['clue'],r['angle'],{'arg0':1711+i,'arg1':i})]
