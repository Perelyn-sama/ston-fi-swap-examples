import { CompilerConfig } from '@ton/blueprint';

export const compile: CompilerConfig = {
    lang: 'tolk',
    entrypoint: 'contracts/stonfi_v2_swap.tolk',
    withStackComments: true,
    withSrcLineComments: true,
    experimentalOptions: '',
};
