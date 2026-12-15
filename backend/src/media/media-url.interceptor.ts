import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { map, Observable } from 'rxjs';
import { MediaUrlSigner } from './media-url.signer';

/** Signs every `/uploads/...` URL found in HTTP JSON responses. */
@Injectable()
export class MediaUrlInterceptor implements NestInterceptor {
  constructor(private readonly signer: MediaUrlSigner) {}

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    if (context.getType() !== 'http') return next.handle();
    return next
      .handle()
      .pipe(map((body: unknown) => this.signer.signDeep(body)));
  }
}
