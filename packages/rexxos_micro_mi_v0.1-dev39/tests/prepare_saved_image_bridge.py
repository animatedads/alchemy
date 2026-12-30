#!/usr/bin/env python3
"""Generate the r13938 MemoryObject image-loading replacement in scratch.
Do not change the checkout or the interpreter's object restoration code.
"""
import pathlib, sys
START='void MemoryObject::loadImage(char *&imageBuffer, size_t &imageSize)\n{'
END='\n}\n\n\n/**\n * Load the image file into storage'
BODY='''void MemoryObject::loadImage(char *&imageBuffer, size_t &imageSize)
{
    umi::SavedImageView image{};
    if (!umi::get_saved_image(image))
    {
        Interpreter::logicError("trusted startup image not provisioned");
        return;
    }
    // Retain the upstream old-space allocation convention: request the total
    // file size, then report only the bytes of object data actually copied.
    imageBuffer = (char *)memoryObject.allocateImageBuffer(image.file_size);
    if (!imageBuffer || !umi::copy_saved_image(image, imageBuffer, image.file_size))
    {
        Interpreter::logicError("cannot copy trusted startup image");
        return;
    }
    imageSize = image.body_size;
}'''
def transform(text):
    if text.count(START)!=1: raise ValueError('unexpected loadImage signature')
    a=text.index(START); b=text.index(END,a)+2
    old=text[a:b]
    for marker in ('SysProcess::getLibraryLocation()', 'SystemInterpreter::getEnvironmentVariable("PATH", path)', 'SysFileSystem::primitiveSearchName(BASEIMAGE', 'Interpreter::logicError("cannot locate startup image " BASEIMAGE)'):
        if marker not in old: raise ValueError('unexpected r13938 body: '+marker)
    return '#include "SavedImage.hpp"\n'+text[:a]+BODY+text[b:]
if __name__=='__main__':
    if len(sys.argv)!=3: sys.exit('usage: prepare_saved_image_bridge.py original.cpp new.cpp')
    original=pathlib.Path(sys.argv[1]); dest=pathlib.Path(sys.argv[2]);
    result=transform(original.read_text())
    with dest.open('x') as f: f.write(result)
