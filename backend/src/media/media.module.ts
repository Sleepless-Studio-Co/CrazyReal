import { Global, Module } from '@nestjs/common';
import { APP_INTERCEPTOR } from '@nestjs/core';
import { MediaUrlSigner } from './media-url.signer';
import { MediaUrlInterceptor } from './media-url.interceptor';

@Global()
@Module({
  providers: [
    MediaUrlSigner,
    { provide: APP_INTERCEPTOR, useClass: MediaUrlInterceptor },
  ],
  exports: [MediaUrlSigner],
})
export class MediaModule {}
