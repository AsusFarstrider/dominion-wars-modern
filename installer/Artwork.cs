using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;

class Artwork {
    [DllImport("kernel32", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern IntPtr LoadLibraryEx(string path,IntPtr file,uint flags);
    [DllImport("binkw32.dll", EntryPoint="_BinkOpen@8")] static extern IntPtr Open(string path,uint flags);
    [DllImport("binkw32.dll", EntryPoint="_BinkDoFrame@4")] static extern int Decode(IntPtr video);
    [DllImport("binkw32.dll", EntryPoint="_BinkCopyToBuffer@28")] static extern int Copy(IntPtr v,IntPtr p,int stride,int height,int x,int y,int format);
    [DllImport("binkw32.dll", EntryPoint="_BinkNextFrame@4")] static extern void Next(IntPtr v);
    [DllImport("binkw32.dll", EntryPoint="_BinkClose@4")] static extern void Close(IntPtr video);
    static FileStream Verified(string file,string hash) {
        var f=File.OpenRead(file);
        using(var sha=SHA256.Create())
            if(BitConverter.ToString(sha.ComputeHash(f)).Replace("-","")!=hash) throw new InvalidDataException(file);
        f.Position=0;
        return f;
    }
    static void ReadFrame(IntPtr v,Bitmap bmp) {
        Decode(v);
        var data=bmp.LockBits(new Rectangle(0,0,800,364),ImageLockMode.WriteOnly,PixelFormat.Format32bppRgb);
        try { Copy(v,data.Scan0,data.Stride,364,0,0,unchecked((int)0x80000003)); }
        finally { bmp.UnlockBits(data); }
    }
    static void Movie(string root,string dest) {
        string dll=Path.Combine(root,"binkw32.dll"), movie=Path.Combine(root,@"rs\Video\IntroDS9.bik");
        using(var codec=Verified(dll,"65358B3CDE7281DF10CB68AC8E1C9F8705893A47DF33F87BB882073FD0955C90"))
        using(var input=Verified(movie,"1B1E6E1E87C868F228252AF84C31A0D6F92EFA10A743EC32D47D6BFED9C41691"))
        using(var bmp=new Bitmap(800,364,PixelFormat.Format32bppRgb)){
            if(LoadLibraryEx(dll,IntPtr.Zero,0x800)==IntPtr.Zero) throw new InvalidOperationException("Codec load failed");
            IntPtr v=Open(movie,0);
            if(v==IntPtr.Zero) throw new InvalidDataException(movie);
            try {
                int[] ids={2,24,25,32,36,43,53,55,82,88,90,93};
                int[] frames={91,1411,1471,1891,2131,2551,3151,3271,4891,5251,5371,5551};
                for(int frame=1,i=0;i<ids.Length;frame++){
                    if(frame==frames[i]){
                        ReadFrame(v,bmp);
                        bmp.Save(Path.Combine(dest,".dw-background-"+ids[i].ToString("000")+".png"),ImageFormat.Png);
                        i++;
                    }else Decode(v);
                    if(i<ids.Length)Next(v);
                }
            } finally { Close(v); }
        }
    }

    // Only the two fixed title resources in the verified 1.04 BOLT archive.
    static byte[] Expand(byte[] input,int pos,int size){
        byte[] data=new byte[size];
        int n=0,dist=0,len=0,prefix=0;
        while(n<size){
            int op=input[pos++];
            if(op>=192){dist=dist*64+(op&63);prefix++;continue;}
            if(op>=160){len=len*32+(op&31);prefix++;continue;}
            if(op>=144){dist=dist*4+((op>>2)&3);len=len*4+(op&3);prefix++;continue;}
            if(op>=128){
                int count=len*16+(op&15)+1;
                Buffer.BlockCopy(input,pos,data,n,count);n+=count;pos+=count;
            }else{
                int distance=dist*16+(op&15)+1;
                int count=len*8+(op>>4)+prefix+2;
                while(count-->0){data[n]=data[n-distance];n++;}
            }
            dist=len=prefix=0;
        }
        return data;
    }
    static void Title(string root,string dest){
        using(var file=Verified(Path.Combine(root,@"rs\Bolts\ds9blt.blt"),"40AD59D38A6424558F80837735A47B5B9083B35C298BA4E49E8198A6F7BD2A8B"))
        using(var bmp=new Bitmap(800,600,PixelFormat.Format8bppIndexed)){
            var bytes=new BinaryReader(file).ReadBytes(202897);
            var pal=Expand(bytes,60992,774);
            var pixels=Expand(bytes,61754,480024);
            var colors=bmp.Palette;
            for(int i=0;i<256;i++)colors.Entries[i]=Color.FromArgb(pal[6+i*3],pal[7+i*3],pal[8+i*3]);
            bmp.Palette=colors;
            var data=bmp.LockBits(new Rectangle(0,0,800,600),ImageLockMode.WriteOnly,bmp.PixelFormat);
            Marshal.Copy(pixels,24,data.Scan0,480000);
            bmp.UnlockBits(data);
            bmp.Save(Path.Combine(dest,".dw-title.png"),ImageFormat.Png);
        }
    }
    public static void Generate(string root,string dest){
        Title(root,dest);
        Movie(root,dest);
    }
    static int Main(string[] args){
        try { Generate(args[0],args[1]); return 0; }
        catch(Exception){ return 1; }
    }
}

