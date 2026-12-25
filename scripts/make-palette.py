# Tao bang mau assets/sprites/palette.png + palette.v (python3 scripts/make-palette.py)
import os,struct,zlib
C='''tuyet f4f6fb|tuyet2 dbe3f0|bang1 8fd0e0|bang2 5fa9c9|bang3 c9f0f2|dat1 cf9a5c|dat2 b98148|dat3 9a6638
ra1 b8965a|ra2 9c7b45|ra3 d4b676|go1 6b4630|go2 87593a|go3 4a3024|cua ffd98a|cua2 ffb648
hoa1 f7a8bf|hoa2 ffd3de|hoa3 e87f9f|thong1 2f7a68|thong2 3f957c|thong3 25614f|dem1 3b5f96|dem2 5480b8
nui1 8f93b0|nui2 a9acc6|nui3 767a9a|nui4 c9a6b4|nuid1 3d4a7c|nuid2 50609a|nuid3 2f3a66|den 2b2028
cham 2c3f78|cham2 3e58a0|do d9404a|cam f08a3c|vang ffcf4a|vang2 e8a92c|la 58a85a|trang ffffff
long1 e9dccb|long2 b7a08c|long3 8f7866|hong f79aa6|lon1 4a4350|lon2 6a6072|mui e58c97|da1 8a8c98
da2 a2a4b0|da3 71737f|tre1 b7b257|tre2 8f9440|tre3 d8d07c|rom1 eec45a|rom2 d4a23f|rom3 b0802d'''.replace('\n','|').split('|')
r=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');im=[[(255,255,255)]*64 for _ in range(128)]
v='module main\n\n// Tao boi scripts/make-palette.py: so o mau trong assets/sprites/palette.png\n'
for i,s in enumerate(C):
    n,h=s.split();c=tuple(int(h[k:k+2],16) for k in(0,2,4));v+=f'const m_{n} = {i}\n'
    for y in range(8):
        for x in range(8):im[i//8*8+y][i%8*8+x]=c
open(r+'/palette.v','w').write(v)
def ch(t,d):return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
raw=b''.join(b'\0'+bytes(x for p in row for x in p) for row in im)
open(r+'/assets/sprites/palette.png','wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',64,128,8,2,0,0,0))+ch(b'IDAT',zlib.compress(raw))+ch(b'IEND',b''))
open(r+'/assets/sprites/palette.png.meta','w').write('id: hsv10020\nkind: texture\nversion: 1\nfilter: nearest\n')
